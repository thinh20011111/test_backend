# frozen_string_literal: true

class UnfavouriteCommentWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(account_id, status_id)
    UnfavouriteCommentService.new.call(Account.find(account_id), Comment.find(status_id))
  rescue ActiveRecord::RecordNotFound => e
    logger = Logger.new('log/unfavourite.log')
    logger.error(e.message)
    true
  end
end
