# frozen_string_literal: true

class PageUnfavouriteCommentWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(page_id, comment_id)
    PageUnfavouriteCommentService.new.call(page_id, Comment.find(comment_id))
  rescue ActiveRecord::RecordNotFound
    true
  end
end
