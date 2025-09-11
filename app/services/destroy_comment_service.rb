# frozen_string_literal: true

class DestroyCommentService < BaseService
  include Authorization
  include Payloadable

  # @param [Status] reblogged_status Status to be reblogged

  def call(comment)
    @comment = comment
    @comment.discard
    RemovalCommentWorker.new.perform(@comment.id, immediate: true)
    comment.replies.each do |child|
      child.discard
      RemovalCommentWorker.new.perform(child.id, immediate: true)
    end
  end
end
