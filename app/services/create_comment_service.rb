# frozen_string_literal: true

class CreateCommentService < BaseService
  include Redisable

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
  def call(account, status, options = {})
    @status = status
    @account     = account
    @options     = options
    @text        = @options[:text] || ''
    @in_reply_to = @options[:thread]
    @tags = @options[:tags]

    if @status.group_id
      set_group
    elsif @status.page_id
      set_page
    end

    return idempotency_duplicate if idempotency_given? && idempotency_duplicate?

    validate_off_comment!

    validate_media!

    preprocess_attributes!

    process_comment!
    postprocess_comment if @comment.processing == 'done'

    redis.setex(idempotency_key, 3_600, @comment.id) if idempotency_given?
    # SyncStatusCommentWorker.perform_async(@comment.id)
    @comment
  end

  private

  def set_group
    # If this is a reply, we want the group to be the same group that the status we're
    # replying to has set to keep a consistent thread.
    #
    # If it's not a reply, use the group_id from options, since this is a top-level status.
    group_id = @status&.group_id
    @group = Rails.cache.fetch("group-#{group_id}") { Group.find(group_id) }
  end

  def set_page
    page_id = @status&.page_id
    raise Mastodon::ValidationError, 'Không thể đăng bài do bạn đã chặn trang này' if @account.excluded_from_timeline_page_ids.include?(page_id)
    @page = Rails.cache.fetch("page-#{page_id}") { Page.find(page_id) }
  end

  def preprocess_attributes!
    @sensitive    = (@options[:sensitive].nil? ? @account.user&.setting_default_sensitive : @options[:sensitive]) || @options[:spoiler_text].present?
    @text         = @options.delete(:spoiler_text) if @text.blank? && @options[:spoiler_text].present?

    if @group && @page.nil?
      if @group.inactivate_reason
        raise Mastodon::ValidationError, 'Nhóm đã tạm dừng.'
      end

      if @group.group_removed_accounts.where(account_id: @account.id).exists?
        raise Mastodon::ValidationError, 'Tài khoản đã bị xoá khỏi nhóm.'
      end
      @group_account = Rails.cache.fetch("group_account-#{@group[:id]}-#{@account[:id]}") do
        GroupAccount.where(group_id: @group[:id], account_id: @account[:id]).select(:id, :role).first&.attributes
      end
      if @group_account.nil? && @group[:is_private]
        raise Mastodon::ValidationError, 'Vui lòng tham gia nhóm để có thể đăng nội dung. '
      end
    end
  rescue ArgumentError
    raise ActiveRecord::RecordInvalid
  end

  def process_comment!
    @keyword = []
    ApplicationRecord.transaction do
      @comment = @account.comments.create!(comment_attributes)
      if @options[:extra_body].present? && @options[:extra_body]['description'] == 'sticky'
        store_history_sticker
      end
    end

    if @tags
      user_entity_ids = @tags.select { |tag| tag[:entity_type] == 'Account' }.map { |tag| tag[:entity_id] }
      # accounts = Account.where(id: user_entity_ids).includes(:account_setting).index_by(&:id)

      tags_data = @tags.map do |tag|
        need_review = false
        # if tag[:entity_type] == 'Account'
        #   mentioned_account = accounts[tag[:entity_id].to_i]
        #   # Bạn có thể thêm điều kiện kiểm tra cho silent ở đây
        #   need_review = mentioned_account.id != @account.id && mentioned_account.account_setting&.review_tag_on_profile
        # end
        { **tag, mentions_status: need_review ? 'pending' : 'approved', account_id: @comment.account_id, comment_id: @comment.id }
      end

      CommentTag.insert_all(tags_data) if tags_data.present?
      CommentTagNotificationWorker.perform_async(@comment, user_entity_ids.to_json) if @status.visibility.to_s != 'private'

    end

    if @group&.monitored_keywords
      text = comment_attributes[:text]
      if @tags.present?
        @tags.each do |tag|
          text = text.gsub(tag[:entity_id].to_s, '')
        end
      end

      @keywords = @group.monitored_keywords.filter { |k| text.include? k }
      if @keywords.present?
        GroupStatusAlert.create!(group: @group, status: @status, keywords: @keywords, comment_id: @comment.id)
        GroupNotificationAdminWorker.perform_async(@group.id, @status.id, :group_status_alert)
      end
    end

    if @page&.monitored_keywords
      @keywords = @page.monitored_keywords.filter { |k| comment_attributes[:text].downcase.include? k }
      if @keywords.present?
        PageStatusAlert.create!(page: @page, status: @status, keywords: @keywords, comment_id: @comment.id)
        PageNotificationAdminWorker.perform_async(@page.id, @status.id, @status.class.name, :page_status_alert)
      end
    end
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

  def postprocess_comment
    # CommentWorker.perform_async(@status.id) if @keywords.blank?
    # TextClassificationWorker.perform_async(comment.id)
    CommentClassificationWorker.perform_async(@comment.id)
  end

  def validate_off_comment!
    if @status&.off_comment || @status&.off_comment?(@account, @options[:page_owner_id])
      raise Mastodon::ValidationError, 'Off comment'
    end
  end

  def validate_media!
    return if @options[:media_ids].blank? || !@options[:media_ids].is_a?(Enumerable)

    raise Mastodon::ValidationError, I18n.t('media_attachments.validations.too_many') if @options[:media_ids].size > 50 || @options[:poll].present?

    @media = @account.comment_attachments.where(comment_id: nil).where(id: @options[:media_ids].take(50).map(&:to_i))

    check_media = CommentAttachment.where(id: @options[:media_ids], remote_url: :pending, comment_id: nil).where.not(video_id: nil).exists?
    check_pending_media = CommentAttachment.where(id: @options[:media_ids], processing: [:queued, :in_progress]).exists?

    @options[:processing] = :pending if check_media || check_pending_media

    # raise Mastodon::ValidationError, I18n.t('media_attachments.validations.images_and_video') if @media.size > 1 && @media.find(&:audio_or_video?)
    # raise Mastodon::ValidationError, I18n.t('media_attachments.validations.not_ready') if @media.any?(&:not_processed?)
  end

  def language_from_option(str)
    ISO_639.find(str)&.alpha2
  end

  def process_tags_service
    ProcessTagsService.new
  end

  def idempotency_key
    "idempotency:comment:#{@account.id}:#{@options[:idempotency]}"
  end

  def idempotency_given?
    @options[:idempotency].present?
  end

  def idempotency_duplicate
    @account.comments.find(@idempotency_duplicate)
  end

  def idempotency_duplicate?
    @idempotency_duplicate = redis.get(idempotency_key)
  end

  def scheduled_in_the_past?
    @scheduled_at.present? && @scheduled_at <= Time.now.utc + MIN_SCHEDULE_OFFSET
  end

  def comment_attributes
    {
      status_id: @status.id,
      text: @text,
      comment_attachments: @media || [],
      thread: @in_reply_to,
      sensitive: @sensitive,
      # spoiler_text: @options[:spoiler_text] || '',
      # language: language_from_option(@options[:language]) || @account.user&.setting_default_language&.presence || LanguageDetector.instance.detect(@text, @account),
      rate_limit: @options[:with_rate_limit],
      extra_body: @options[:extra_body] || '{}',
      page_owner_id: @options[:page_owner_id],
      processing: @options[:processing],
    }.compact
  end
end
