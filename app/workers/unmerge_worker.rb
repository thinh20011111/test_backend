# frozen_string_literal: true

class UnmergeWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'pull'

  def perform(from_account_id, into_account_id)
    FeedManager.instance.unmerge_from_home(Account.find(from_account_id), Account.find(into_account_id))
    FeedManager.instance.unmerge_from_friend(Account.find(from_account_id), Account.find(into_account_id))
  rescue ActiveRecord::RecordNotFound
    true
  end
end
