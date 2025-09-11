# frozen_string_literal: true

class PostStatusService < BaseService
  include Redisable

  MIN_SCHEDULE_OFFSET = 5.minutes.freeze

  # Post a text status update, fetch and notify remote users mentioned
  # @param [Account] account Account from which to post
  # @param [Hash] options
  # @option [String] :text Message
  # @option [Status] :thread Optional status to reply to
  # @option [Boolean] :sensitive
  # @option [String] :visibility
  # @option [String] :spoiler_text
  # @option [String] :language
  # @option [String] :scheduled_at
  # @option [Hash] :poll Optional poll to attach
  # @option [Enumerable] :media_ids Optional array of media IDs to attach
  # @option [Doorkeeper::Application] :application
  # @option [String] :idempotency Optional idempotency key
  # @option [Boolean] :with_rate_limit
  # @return [Status]
  def call(account, options = {})
    @account     = account
    @options     = options
    @text        = @options[:text] || ''
    @in_reply_to = @options[:thread]
    @mention_ids = @options[:mention_ids]
    @tags = @options[:tags]

    @auto_join_group = @options[:autoJoinGroup] || false
    if @options[:group_id] || @in_reply_to&.group_id
      set_group
    elsif @options[:page_id] || @in_reply_to&.page_id
      set_page
    end
    set_entity_id if @in_reply_to.present?
    return idempotency_duplicate if idempotency_given? && idempotency_duplicate?

    if (@options[:post_type].nil? || @options[:post_type] == 'default') && !@page.nil? && @media&.length == 1 && !@media[0]&.image? && @media[0].file.meta['original']['duration'] > 300
      @options[:post_type] = 'watch'
    end

    validate_share!
    validate_off_comment!
    validate_comment_moderation!
    validate_mention!
    validate_media!
    validate_target_account!

    validate_moment_or_watch_livestream!
    validate_watch!
    preprocess_attributes!

    if @options[:target_account_id].nil? && @options[:page_id].blank? && @options[:group_id].blank? && @options[:event_id].blank? && @options[:project_id].blank? && @in_reply_to.nil?
      @options[:target_account_id] = @account.id
    end

    if scheduled?
      schedule_status!
    else
      process_status!
      postprocess_status if @status.processing == 'done'
      bump_potential_friendship!
    end
    if @options[:group_id]
      owner_id = @options[:group_id]
      owner_type = 'Group'
    elsif @options[:page_id]
      owner_id = @options[:page_id]
      owner_type = 'Page'
    elsif @options[:event_id]
      owner_id = @options[:event_id]
      owner_type = 'Event'
    elsif @options[:project_id]
      owner_id = @options[:project_id]
      owner_type = 'Project'
    else
      owner_id = @options[:target_account_id]
      owner_type = 'Account'
    end

    @media&.each do |media|
      media.update_columns(visibility: @visibility, post_type: @scheduled_status&.post_type || @status&.post_type, owner_id: owner_id, owner_type: owner_type)
    end
    extract_audio
    redis.setex(idempotency_key, 3_600, @status.id) if idempotency_given?
    # SyncCommentWorker.perform_async(@status.id)
    @status
  end

  private

  def set_group
    # If this is a reply, we want the group to be the same group that the status we're
    # replying to has set to keep a consistent thread.
    #
    # If it's not a reply, use the group_id from options, since this is a top-level status.
    group_id = @in_reply_to&.group_id || @options[:group_id]
    @group = Rails.cache.fetch("groups/#{group_id}") { Group.find(group_id) }
    # Write `group_id` back into `@options`, since scheduled statuses uses it
    @options[:group_id] = group_id
  end

  def set_page
    page_id = @in_reply_to&.page_id || @options[:page_id]
    raise Mastodon::ValidationError, 'Không thể đăng bài do bạn đã chặn trang này' if @account.excluded_from_timeline_page_ids.include?(page_id)
    @page = Rails.cache.fetch("page-#{page_id}") { Page.find(page_id) }
    @options[:page_id] = page_id
  end

  def set_entity_id
    @options[:event_id] = @in_reply_to.event_id
    @options[:project_id] = @in_reply_to.project_id
    @options[:course_id] = @in_reply_to.course_id
  end

  def preprocess_attributes!
    @sensitive    = (@options[:sensitive].nil? ? @account.user&.setting_default_sensitive : @options[:sensitive]) || @options[:spoiler_text].present?
    @text         = @options.delete(:spoiler_text) if @text.blank? && @options[:spoiler_text].present?
    @visibility   = @options[:visibility] || @account.user&.setting_default_privacy
    @visibility   = :friend if @visibility&.to_sym == :public && @account.silenced?
    if @options[:event_id].present?
      @visibility = Event.find_by!(id: @options[:event_id]).visibility
    end
    @scheduled_at = Time.zone.parse(@options[:scheduled_at]) if @options[:scheduled_at].present?
    @scheduled_at = nil if scheduled_in_the_past?

    if @group && @page.nil?
      if @group.inactivate_reason
        raise Mastodon::ValidationError, 'Nhóm đã tạm dừng.'
      end

      if @group.group_removed_accounts.where(account_id: @account.id).exists?
        raise Mastodon::ValidationError, 'Tài khoản đã bị xoá khỏi nhóm.'
      end
      @visibility = :public
      @group_account = Rails.cache.fetch("group_account-#{@group[:id]}-#{@account[:id]}") do
        GroupAccount.where(group_id: @group[:id], account_id: @account[:id]).select(:id, :role).first&.attributes
      end
      if @group_account.nil?
        if @group[:is_private]
          raise Mastodon::ValidationError, 'Vui lòng tham gia nhóm để có thể đăng nội dung. '
        elsif @in_reply_to.nil?
          raise Mastodon::ValidationError, 'Vui lòng tham gia nhóm để có thể đăng nội dung. '
        end
      end
      if @group_account && (@group_account['role'] != 'admin' && @group_account['role'] != 'moderator') && status_attributes[:thread].nil?
        if @group[:post_approval_setting] == 'ADMIN_ONLY'
          raise Mastodon::ValidationError, 'Chỉ có quản trị viên mới có quyền đăng bài'
        elsif @group[:post_permission_setting] == 'ADMIN_ONLY'
          @visibility = :pending
        end
      end
    end
    if @page && @group.nil? && status_attributes[:thread].nil? && !@page.page_accounts.where(account_id: @account.id, role: [:owner, :admin, :moderator]).exists?
      raise Mastodon::ValidationError, 'Không phải quản trị viên của page'
    end
  rescue ArgumentError
    raise ActiveRecord::RecordInvalid
  end

  def process_status!
    @keyword = []
    ApplicationRecord.transaction do
      if status_attributes[:thread].nil? && @media.present? && @media.length > 1
        @media.each do |media|
          param_status = { post_type: :media, page: @page, page_owner_id: @page.nil? && @in_reply_to&.id.nil? ? nil : @options[:page_owner_id], group: @group }
          param_status = param_status.merge(text: media[:description]) if media[:description]
          @status_media = @account.statuses.create(param_status)
          media.update(status_media: @status_media)
        end
        @status = @account.statuses.create!(status_attributes)
      elsif @media.present? && @media.length == 1
        @status = @account.statuses.create!(status_attributes)
        @media[0].update(status_media: @status)
      else
        @status = @account.statuses.create!(status_attributes)
        if @options[:extra_body].present? && @options[:extra_body]['description'] == 'sticky'
          store_history_sticker
        end
        # if status_attributes[:thread].present?
        #   check_commented = Status.where(in_reply_to_id: status_attributes[:thread].id, account_id: @status.account_id).where.not(id: @status.id).exists?
        #   unless check_commented
        #     Status.find_by!(id: status_attributes[:thread].id).status_stat&.increment!(:custom_comment_count)
        #   end
        # end
      end

      if @mention_ids.present?
        accounts = Account.where(id: @mention_ids).includes(:account_setting).index_by(&:id)
        mention_records = @mention_ids.map do |mention_id|
          mentioned_account = accounts[mention_id.to_i]
          need_review = mentioned_account.id != @account.id && mentioned_account.account_setting.review_tag_on_profile
          {
            account_id: mention_id,
            status_id: @status.id,
            mentions_status: need_review ? 'pending' : 'approved',
          }
        end
        Mention.insert_all(mention_records)
      end

      if @tags
        user_entity_ids = @tags.select { |tag| tag[:entity_type] == 'Account' }.map { |tag| tag[:entity_id] }
        accounts = Account.where(id: user_entity_ids).includes(:account_setting).index_by(&:id)

        tags_data = @tags.map do |tag|
          need_review = true
          if tag[:entity_type] == 'Account'
            mentioned_account = accounts[tag[:entity_id].to_i]
            # Bạn có thể thêm điều kiện kiểm tra cho silent ở đây
            need_review = mentioned_account.id != @account.id && mentioned_account.account_setting&.review_tag_on_profile
          end
          { **tag, silent: need_review, mentions_status: need_review ? 'pending' : 'approved', account_id: @status.account_id, status_id: @status.id }
        end

        StatusTag.insert_all(tags_data) if tags_data.present?
        StatusTagNotificationWorker.perform_async(@status.id, @mention_ids.to_json) if @status.visibility.to_s != 'private'
      end
    end

    # abort @status.visibility.to_s.inspect

    if @group&.monitored_keywords
      text = status_attributes[:text]
      if @tags.present?
        @tags.each do |tag|
          text = text.gsub(tag[:entity_id].to_s, '')
        end
      end

      @keywords = @group.monitored_keywords.filter { |k| text.include? k }
      if @keywords.present?
        GroupStatusAlert.create!(group: @group, status: @status, keywords: @keywords)
        GroupNotificationAdminWorker.perform_async(@group.id, @status.id, :group_status_alert)
      end
    end

    if @group && @status.visibility.to_s == 'pending'
      GroupNotificationAdminWorker.perform_async(@group.id, @status.id, :group_pending_status)
    end

    if @page&.monitored_keywords
      @keywords = @page.monitored_keywords.filter { |k| status_attributes[:text].downcase.include? k }
      if @keywords.present?
        PageStatusAlert.create!(page: @page, status: @status, keywords: @keywords)
        PageNotificationAdminWorker.perform_async(@page.id, @status.id, @status.class.name, :page_status_alert)
      end
    end

    unless @in_reply_to.nil?
      # SuggestionPostCategoryWorker.perform_async(@status.account_id, @in_reply_to.id, 'comment')
    end

    process_hashtags_service.call(@status)
    process_mentions_service.call(@status) if @status.visibility != 'private'
    # process_tags_service.call(@status, @mention_ids, @tags)
  end

  def store_history_sticker
    link = @options[:extra_body]['link']
    sticker = HistorySticker.where(account_id: @account.id, link: link).first_or_initialize
    if sticker.persisted?
      sticker.update(updated_at: Time.now)
    else
      sticker.save
    end
  end

  def schedule_status!
    status_for_validation = @account.statuses.build(status_attributes)

    if status_for_validation.valid?
      # status_for_validation.destroy
      @scheduled_status = @account.statuses.create(status_attributes.merge(visibility: 'scheduled'))
      # The following transaction block is needed to wrap the UPDATEs to
      # the media attachments when the scheduled status is created

      ApplicationRecord.transaction do
        @status = @account.scheduled_statuses.create!(scheduled_status_attributes.merge(status: @scheduled_status))
        if @mention_ids.present?
          mention_records = @mention_ids.map { |mention_id| { account_id: mention_id, status_id: @scheduled_status.id } }
          Mention.insert_all(mention_records)
        end

        if @tags
          tags_data = @tags.map do |tag|
            need_review = true
            if tag[:type] == 'user'
              mentioned_account = Account.find(tag[:entity_id])
              # Bạn có thể thêm điều kiện kiểm tra cho silent ở đây
              # ví dụ:
              need_review = mentioned_account.id != @account.id && mentioned_account.account_setting&.review_tag_on_profile
            end
            { **tag, silent: need_review, mentions_status: need_review ? 'pending' : 'approved', account_id: @scheduled_status.account_id, status_id: @scheduled_status.id }
          end

          StatusTag.insert_all(tags_data) if tags_data.present?
        end
      end
    else
      raise ActiveRecord::RecordInvalid
    end
  end

  def extract_audio
    # ExtractAudioWorker.new.perform(@status.id) if @status.post_type == 'moment'
  end

  def postprocess_status
    # CommentWorker.perform_async(@status.id) if @status.reply? && @keywords.blank?
    TextClassificationWorker.perform_async(@status.id)

    #  Gửi sang hệ thống quản trị nội dung
    # if @status.processing.to_s == 'done' && !@status.reply?
    #   @status.push_content_service
    # end
  end

  def validate_share!
    if [@options[:shared_event_id], @options[:shared_group_id], @options[:shared_page_id], @options[:shared_project_id], @options[:shared_recruit_id], @options[:shared_course_id], @options[:shared_product_id], @options[:shared_music_id]].compact.length > 1
      raise Mastodon::ValidationError
    end
  end

  def validate_off_comment!
    return if @in_reply_to.nil?
    if @in_reply_to&.off_comment || @in_reply_to&.thread&.off_comment || (@in_reply_to.in_reply_to_id.nil? && @in_reply_to&.off_comment?(@account, @options[:page_owner_id]))
      raise Mastodon::ValidationError, 'Off comment'
    end
  end

  def validate_comment_moderation!
    return if @in_reply_to.nil?
    raise Mastodon::NotPermittedError if @in_reply_to.in_reply_to_id.nil? && @in_reply_to.off_comment?(@account, @options[:page_owner_id])
    # if @options[:page_owner_id].present? && @in_reply_to.comment_moderation == 'tag' && @in_reply_to.status_tags.present? && @in_reply_to.status_tags.where(entity_type: 'Page', entity_id: @options[:page_owner_id]).present?
    #   true
    # else
    #   raise Mastodon::NotPermittedError
    # end
  end

  def validate_mention!
    raise Mastodon::ValidationError, I18n.t('Mentions too many') if @options[:mention_ids] && @options[:mention_ids].size > 50
    raise Mastodon::ValidationError, I18n.t('Tags too many') if @options[:tags] && @options[:tags].size > 50
  end

  def validate_media!
    return if @options[:media_ids].blank? || !@options[:media_ids].is_a?(Enumerable)

    raise Mastodon::ValidationError, I18n.t('media_attachments.validations.too_many') if @options[:media_ids].size > 50 || @options[:poll].present?

    @media = @account.media_attachments.where(status_id: nil).where(id: @options[:media_ids].take(50).map(&:to_i))

    check_media = MediaAttachment.where(id: @options[:media_ids], remote_url: :pending, status_id: nil).where.not(video_id: nil).exists?
    check_pending_media = MediaAttachment.where(id: @options[:media_ids], processing: [:queued, :in_progress]).exists?

    @options[:processing] = :pending if check_media || check_pending_media

    # raise Mastodon::ValidationError, I18n.t('media_attachments.validations.images_and_video') if @media.size > 1 && @media.find(&:audio_or_video?)
    # raise Mastodon::ValidationError, I18n.t('media_attachments.validations.not_ready') if @media.any?(&:not_processed?)
  end

  def validate_target_account!
    return unless @options[:target_account_id].present?
    raise Mastodon::ValidationError, 'Bad Request' if @page || @group || @event
    @target_account = Account.find(@options[:target_account_id])
    raise Mastodon::ValidationError, 'Không có quyền' if !@account.friends?(@target_account) || @target_account.account_setting&.allow_post_status == 'private'
  end

  def validate_moment_or_watch_livestream!
    return unless %w(moment watch livestream).include? @options[:post_type]
    if @media.blank?
      raise Mastodon::ValidationError, I18n.t('media_attachments.validations.presence')
    elsif @media.length > 1
      raise Mastodon::ValidationError, I18n.t('media_attachments.validations.too_many')
    elsif @media[0]&.image?
      raise Mastodon::ValidationError, 'Cannot attach a image'
    end

    if @options[:post_type] == 'moment'
      if @media[0].file.meta['original']['duration'] < 5
        @media[0].destroy!
        raise Mastodon::ValidationError, 'Thời lượng video cần lớn hơn 5s'
      end
      if @media[0].file.meta['original']['duration'] > 301
        @media[0].destroy!
        raise Mastodon::ValidationError, 'Thời lượng video tối đa là 5 phút'
      end
    end

    if @options[:post_type] == 'watch' && @media[0].file.meta['original']['duration'] < 120 && !@options[:page_id].nil?
      @options[:post_type] = 'default'
    end

    if (@options[:group_id] || @options[:project_id] || @options[:event_id] || @options[:course_id]) && @options[:post_type] != 'moment'
      @options[:post_type] = 'default'
    end

    if @options[:post_type] == 'watch' && @media[0].file.meta['original']['duration'] < 120
      @media[0].destroy!
      raise Mastodon::ValidationError, 'Thời lượng video cần lớn hơn 2 phút'
    end
  end

  def validate_watch!
    return unless %w(watch moment).include? @options[:post_type]
    if @page.nil? && @options[:post_type] == 'watch' && @options[:series_id].nil?
      raise Mastodon::ValidationError, 'Not found page'
    end
    return if @options[:series_id].nil?
    @series = Series.find(@options[:series_id])
    @page = @series.page
    if @series.nil?
      raise Mastodon::ValidationError, 'Not found series'
    end
  end

  def language_from_option(str)
    ISO_639.find(str)&.alpha2
  end

  def process_mentions_service
    ProcessMentionsService.new
  end

  def process_tags_service
    ProcessTagsService.new
  end

  def process_hashtags_service
    ProcessHashtagsService.new
  end

  def scheduled?
    @scheduled_at.present?
  end

  def idempotency_key
    "idempotency:status:#{@account.id}:#{@options[:idempotency]}"
  end

  def idempotency_given?
    @options[:idempotency].present?
  end

  def idempotency_duplicate
    if scheduled?
      @account.schedule_statuses.find(@idempotency_duplicate)
    else
      @account.statuses.find(@idempotency_duplicate)
    end
  end

  def idempotency_duplicate?
    @idempotency_duplicate = redis.get(idempotency_key)
  end

  def scheduled_in_the_past?
    @scheduled_at.present? && @scheduled_at <= Time.now.utc + MIN_SCHEDULE_OFFSET
  end

  def bump_potential_friendship!
    return if !@status.reply? || @account.id == @status.in_reply_to_account_id
    ActivityTracker.increment('activity:interactions')
    return if @account.following?(@status.in_reply_to_account_id)
    PotentialFriendshipTracker.record(@account.id, @status.in_reply_to_account_id, :reply)
  end

  def status_attributes
    {
      text: @text,
      media_attachments: @media || [],
      thread: @in_reply_to,
      poll_attributes: poll_attributes,
      # mentions_attributes: mention_attributes,
      status_series_attributes: status_series_attributes,
      status_question_attributes: status_question_attributes,
      status_target_attributes: status_target_attributes,
      life_event_attributes: life_event_attributes,
      allow_notification_posts_attributes: allow_notification_posts_attributes,
      sensitive: @sensitive,
      spoiler_text: @options[:spoiler_text] || '',
      visibility: @visibility,
      language: language_from_option(@options[:language]) || @account.user&.setting_default_language&.presence || LanguageDetector.instance.detect(@text, @account),
      application: @options[:application],
      rate_limit: @options[:with_rate_limit],
      extra_body: @options[:extra_body] || '{}',
      status_background_id: @options[:status_background_id] || nil,
      place_id: @options[:place_id] || nil,
      status_activity_id: @options[:status_activity_id] || nil,
      tagable_page_id: @options[:tagable_page_id] || nil,
      group_id: @group&.id,
      page_id: @page&.id,
      post_type: @options[:post_type] || 'default',
      livestream_type: @options[:livestream_type] || nil,
      album_id: @media ? @options[:album_id] : nil,
      event_id: @options[:event_id],
      project_id: @options[:project_id],
      page_owner_id: @options[:page_owner_id].present? && (@options[:page_id].present? || @in_reply_to.present? || @options[:event_id].present? || @options[:project_id].present? || @options[:course_id].present?) ? @options[:page_owner_id] : nil,
      shared_page_id: @options[:shared_page_id],
      shared_group_id: @options[:shared_group_id],
      shared_event_id: @options[:shared_event_id],
      shared_project_id: @options[:shared_project_id],
      shared_recruit_id: @options[:shared_recruit_id],
      shared_product_id: @options[:shared_product_id],
      course_id: @options[:course_id],
      shared_course_id: @options[:shared_course_id],
      share_product_or_course: @options[:share_product_or_course],
      shared_music_id: @options[:shared_music_id],
      target_account_id: @options[:target_account_id],
      processing: @options[:processing],
      post_id: @options[:post_id],
      backdated_time: @options[:backdated_time],
      post_category_id: 288,
    }.compact
  end

  def scheduled_status_attributes
    {
      scheduled_at: @scheduled_at,
      media_attachments: @media || [],
      params: scheduled_options,
    }
  end

  def poll_attributes
    return if @options[:poll].blank?

    @options[:poll].merge(account: @account, voters_count: 0)
  end

  def mention_attributes
    @mention_ids&.map do |mention_id|
      { account_id: mention_id }
    end
  end

  def status_series_attributes
    return if @options[:post_type] != 'watch'
    return if @series.nil?
    { series: @series, order: @series.media_count }
  end

  def status_question_attributes
    return if @options[:status_question].blank?
    @options[:status_question].merge(account: @account)
  end

  def status_target_attributes
    return if @options[:status_target].blank?
    @options[:status_target].merge(account: @account)
  end

  def life_event_attributes
    return if @options[:life_event].blank?

    @options[:life_event].merge(account: @account)
  end

  def allow_notification_posts_attributes
    [allow: true, account_id: @account.id]
  end

  def scheduled_options
    @options.tap do |options_hash|
      options_hash[:in_reply_to_id]  = options_hash.delete(:thread)&.id
      options_hash[:application_id]  = options_hash.delete(:application)&.id
      options_hash[:scheduled_at]    = nil
      options_hash[:idempotency]     = nil
      options_hash[:with_rate_limit] = false
    end
  end
end
