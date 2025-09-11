# frozen_string_literal: true

class EditStatusService < BaseService
  include Redisable

  # Post a text status update, fetch and notify remote users mentioned
  # @param [Status] status Status being edited
  # @param [Hash] options
  # @option [String] :text Message
  # @option [String] :markdown Optional message in markdown
  # @option [Boolean] :sensitive
  # @option [String] :visibility
  # @option [String] :spoiler_text
  # @option [String] :language
  # @option [Enumerable] :media_ids Optional array of media IDs to attach
  # @option [Doorkeeper::Application] :application
  # @option [String] :idempotency Optional idempotency key
  # @return [Status]
  def call(status, options = {})
    @status      = status
    @account     = status.account
    @options     = options
    @mention_ids = @options[:mention_ids]
    @tags = @options[:tags]
    unless @options[:params][:status].instance_of? String
      @options[:params] = @options[:params].except('status')
    end

    @text = if options[:params].key?(:status)
              @options[:text] || ''
            else
              @status[:text]
            end
    if (@status.page_id.nil? && @options[:comment_moderation] == 'follow') || (!@status.page_id.nil? && @options[:comment_moderation] == 'friend')
      options[:comment_moderation] = @status.comment_moderation
    end
    return idempotency_duplicate if idempotency_given? && idempotency_duplicate?

    # validate_similarity! unless @account.user&.staff? || @account.vpdi?
    # validate_links! unless @account.user&.staff?
    validate_mention_count! unless @account.user&.staff?
    validate_media!
    preprocess_attributes!
    # revision_text = prepare_revision_text

    process_status!
    update_status_target
    postprocess_status!
    if @status.previous_changes[:visibility].present?
      @media.each do |media|
        media.update(visibility: @visibility)
      end
      if @status.visibility_previously_was == 'public'
        @status.delete_gorse
      end
      UserRedisSearch.remove_all(@status.id)

      TextClassificationWorker.perform_async(@status.id)
    end
    # create_revision! revision_text

    # redis.with do |conn|
    #   conn.setex(idempotency_key, 3_600, @status.id) if idempotency_given?
    # end

    @status
  end

  private

  def preprocess_attributes!
    @text = if @options[:params].key?('status')
              @options[:text] || ''
            else
              @status[:text]
            end

    if @options[:params].key?('status') && (@text.blank? && @options[:spoiler_text].present?)
      @text         = @options.delete(:spoiler_text)
    end

    @visibility   = @options[:visibility] || @account.user&.setting_default_privacy
    @visibility   = :friend if @visibility == :public && @account.silenced?
    if @status.page
      @visibility = :public
    end
    if @status.event.present? && @status.event.visibility == 'private'
      @visibility = :private
    end

    # valid turn off comment

    if @status.reply?
      @options[:off_comment] = false
    end

    @media = if @options[:params].key?('media_ids')
               @account.media_attachments.where(status_id: [nil, @status[:id]]).where(id: @options[:media_ids].take(50).map(&:to_i))
             else
               @status.media_attachments
             end
    if @options[:params].key?('media_ids')
      @status.status_media_array.where.not(id: @options[:media_ids]).update(status_media_id: nil)
    end
    # @forbidden_words = []
    # file = File.read('./badword.json')
    # fields = JSON.parse(file)

    # fields.each do |field|
    #   next unless status_attributes[:text].include?(field.downcase)
    #   @forbidden_words = forbidden_words.push(field)
    # end
  rescue ArgumentError
    raise ActiveRecord::RecordInvalid
  end

  def process_status!
    @status_background_id = if @options[:params].key?(:status_background_id)
                              @options[:params][:status_background_id]
                            else
                              @status.status_background_id
                            end

    @status_activity_id = if @options[:params].key?(:status_activity_id)
                            @options[:params][:status_activity_id]
                          else
                            @status.status_activity_id
                          end

    if status_attributes[:in_reply_to_id].nil? && @media.present? && @media.length > 1
      @media.each do |media|
        param_status = { post_type: :media }
        param_status = param_status.merge(text: media[:description]) if media[:description]
        if media.status_media.nil?
          @status_media = @account.statuses.create(param_status)
          media.update(status_media: @status_media)
        else
          media.status_media.update(text: media[:description])
        end
      end

      @status.update!(status_attributes)
    elsif status_attributes[:in_reply_to_id].nil? & @media.present? && @media.length == 1
      @status.update!(status_attributes)
      @media[0].update(status_media: @status)
    else
      @status.update!(status_attributes)

    end

    process_hashtags_service.call(@status)
    if @options[:params].key?(:mention_ids)
      process_mentions_service.call(@status, @mention_ids, true)
    end
    if @options[:params].key?(:tags)
      process_tags_service.call(@status, @mention_ids, @tags)
    end
  end

  def postprocess_status!
    LinkCrawlWorker.perform_async(@status.id) unless @status.spoiler_text?
  end

  def prepare_revision_text
    text              = @status.text
    current_media_ids = @status.media_attachments.pluck(:id)
    if @options[:params].key?(:media_ids)
      new_media_ids = @options[:media_ids].take(50).map(&:to_i)
      if current_media_ids.sort != new_media_ids.sort
        text = '' if text == @options[:text]
        text += ' [Media attachments changed]'
      end
    end
    text.strip
  end

  def create_revision!(text)
    @status.revisions.create!({
                                text: text,
                              })
  end

  def validate_media!
    return if @options[:media_ids].blank? || !@options[:media_ids].is_a?(Enumerable)
    raise Mastodon::ValidationError, I18n.t('media_attachments.validations.too_many') if @options[:media_ids].size > 50
    @options[:processing] = @status.processing
    check_media = MediaAttachment.where(id: @options[:media_ids], remote_url: :pending, status_id: nil).where.not(video_id: nil).first
    @options[:processing] = :pending unless check_media.nil?

    # hasVideoOrGif = @media.find(&:video?) || @media.find(&:gifv?)
    # raise Mastodon::ValidationError, I18n.t('media_attachments.validations.images_and_video') if @media.size > 1 && hasVideoOrGif
  end

  # def validate_similarity!
  #   return true unless StatusSimilarityService.new.call?(@text, @account.id)
  #   raise Mastodon::NotPermittedError, 'Spammy behavior detected!'
  # end

  def validate_links!
    return true unless LinkBlock.block?(@text)
    raise Mastodon::NotPermittedError, "A link you're trying to post has been blocked by the moderation team"
  end

  def validate_mention_count!
    return true if @text.length < 8
    return true if @status.reply?
    return true unless @text.scan(Account::MENTION_RE).length > 8

    raise Mastodon::NotPermittedError, 'Too many @mentions in one post'
  end

  def language_from_option(str)
    ISO_639.find(str)&.alpha2
  end

  def process_mentions_service
    ProcessMentionsService.new
  end

  def process_hashtags_service
    ProcessHashtagsService.new
  end

  def process_tags_service
    ProcessTagsService.new
  end

  def idempotency_key
    "idempotency:status:#{@account.id}:#{@options[:idempotency]}"
  end

  def idempotency_given?
    @options[:idempotency].present?
  end

  def idempotency_duplicate
    @account.statuses.find(@idempotency_duplicate)
  end

  def idempotency_duplicate?
    redis.with do |conn|
      @idempotency_duplicate = conn.get(idempotency_key)
    end
    @idempotency_duplicate
  end

  def life_event_attributes
    return if @options[:life_event].blank?
    @options[:life_event].merge(account: @account)
  end

  def status_attributes
    attributes =
      {
        revised_at: Time.now,
        backdated_timestamp: @options[:backdated_time] ? Mastodon::Snowflake.id_at(Time.zone.parse(@options[:backdated_time].to_s).to_i) : @status.backdated_timestamp,
        backdated_time: @options[:backdated_time] ? Time.zone.parse(@options[:backdated_time].to_s) : @status.backdated_time,
        text: @text,
        extra_body: @options[:extra_body] || '{}',
        media_attachments: @media || [],
        sensitive: (@options[:sensitive].nil? ? @account.user&.setting_default_sensitive : @options[:sensitive]) || @options[:spoiler_text].present?,
        spoiler_text: @options[:spoiler_text] || '',
        visibility: @visibility,
        life_event_attributes: life_event_attributes,
        language: language_from_option(@options[:language]) || @account.user&.setting_default_language&.presence || LanguageDetector.instance.detect(@text, @account),
        application: @options[:application],
        off_comment: @options[:off_comment],
        hidden: @options[:hidden],
        # forbidden_words: @forbidden_words,
        comment_moderation: @status.group.nil? && @status.event.nil? ? @options[:comment_moderation] : @status.comment_moderation,
        status_background_id: @status_background_id,
        status_activity_id: @status_activity_id,
        processing: @options[:processing],
      }.compact.merge(status_background_id: @status_background_id, status_activity_id: @status_activity_id)
    attributes = attributes.merge(place_id: @options[:place_id]) if @options[:params].has_key?(:place_id)
    attributes
  end

  def update_status_target
    if @options[:params].key?(:status_target) && !@status.status_target.nil? && @status.status_target.target_status != 'completed'
      status_target_params = @options[:params][:status_target]
      @status.status_target.update!(content: status_target_params[:content], color: status_target_params[:color])
    end
  end
end
