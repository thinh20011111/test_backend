# frozen_string_literal: true

class MergeMomentWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(from_account_id, into_account_id)
    FeedManager.instance.merge_into_moment(Account.find(from_account_id), Account.find(into_account_id))
  rescue ActiveRecord::RecordNotFound
    true
  ensure
    $redis.del("account:#{into_account_id}:regeneration")
  end
end
