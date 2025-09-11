# frozen_string_literal: true

class RemovalCommentWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(comment_id, options = {})
    RemoveCommentService.new.call(Comment.with_discarded.find(comment_id), **options.symbolize_keys)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
