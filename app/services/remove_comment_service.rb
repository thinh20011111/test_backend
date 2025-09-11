# frozen_string_literal: true

class RemoveCommentService < BaseService
  include Redisable
  include Payloadable

  # Delete a comment
  # @param   [Comment] comment
  # @param   [Hash] options
  # @option  [Boolean] :redraft
  # @option  [Boolean] :immediate
  # @option  [Boolean] :original_removed
  def call(comment, **options)
    @payload = Oj.dump(event: :delete, payload: comment.id.to_s)
    @comment = comment
    @account  = comment.account
    @options  = options

    @comment.discard
    remove_media
    remove_favourites
    remove_comment_tags

    if @options[:immediate] || !@comment.reported?
      @comment.destroy!
      # Report.where(target_account_id: @comment.account_id).where('? = ANY(comment_ids)', @comment.id).delete_all
    end
  end

  private

  def remove_media
    return if @options[:redraft] || (!@options[:immediate])

    @comment.comment_attachments.destroy_all
  end

  def remove_comment_tags
    return if @options[:redraft] || (!@options[:immediate])

    @comment.comment_tags.destroy_all
  end

  def remove_favourites
    return if @options[:redraft] || (!@options[:immediate])
    @comment.comment_favourites.destroy_all
  end
end
