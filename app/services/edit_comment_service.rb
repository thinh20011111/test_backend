# frozen_string_literal: true

class EditCommentService < BaseService
  include Redisable

  # Post a text status update, fetch and notify remote users mentioned
  # @param [Status] status Status being edited
  # @param [Hash] options
  # @option [String] :text Message
  # @option [String] :markdown Optional message in markdown
  # @option [Boolean] :sensitive
  # @option [Enumerable] :media_ids Optional array of media IDs to attach

  # @return [Status]
  def call(comment, options = {})
    @comment = comment
    @status = comment.status
    @account     = comment.account
    @options     = options
    @mention_ids = @options[:mention_ids]
    @tags = @options[:tags]
    unless @options[:params][:status].instance_of? String
      @options[:params] = @options[:params].except('status')
    end

    @text = if options[:params].key?(:status)
              @options[:text] || ''
            else
              @comment[:text]
            end

    @extra_body = if options[:params].key?(:extra_body)
                    @options[:extra_body] || ''
                  else
                    @comment[:extra_body]
                  end
    return idempotency_duplicate if idempotency_given? && idempotency_duplicate?

    validate_media!
    preprocess_attributes!

    process_status!

    @comment
  end

  private

  def preprocess_attributes!
    @text = if @options[:params].key?('status')
              @options[:text] || ''
            else
              @status[:text]
            end

    if @options[:params].key?('status') && (@text.blank? && @options[:spoiler_text].present?)
      @text = @options.delete(:spoiler_text)
    end

    @media = if @options[:params].key?('media_ids')
               @account.comment_attachments.where(status_id: [nil, @status[:id]]).where(id: @options[:media_ids].take(50).map(&:to_i))
             else
               @comment.comment_attachments
             end
    # if @options[:params].key?('media_ids')
    #   @status.status_media_array.where.not(id: @options[:media_ids]).update(status_media_id: nil)
    # end
  rescue ArgumentError
    raise ActiveRecord::RecordInvalid
  end

  def process_status!
    @comment.update!(comment_attributes)

    if @options[:params].key?(:tags)
      process_tags_service.call(@comment, @mention_ids, @tags)
    end
  end

  def validate_media!
    return if @options[:media_ids].blank? || !@options[:media_ids].is_a?(Enumerable)
    raise Mastodon::ValidationError, I18n.t('media_attachments.validations.too_many') if @options[:media_ids].size > 20
    @options[:processing] = @status.processing
    check_media = CommentAttachment.where(id: @options[:media_ids], remote_url: :pending, comment_id: nil).where.not(video_id: nil).first
    @options[:processing] = :pending unless check_media.nil?
  end

  def process_tags_service
    ProcessCommentTagsService.new
  end

  def idempotency_key
    "idempotency:comment:#{@account.id}:#{@options[:idempotency]}"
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

  def comment_attributes
    {
      revised_at: Time.now.utc,
      text: @text,
      extra_body: @extra_body.presence || '{}',
      comment_attachments: @media || [],
      sensitive: (@options[:sensitive].nil? ? @account.user&.setting_default_sensitive : @options[:sensitive]),
      processing: @options[:processing],
    }
  end
end
