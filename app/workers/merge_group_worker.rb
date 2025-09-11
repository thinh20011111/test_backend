# frozen_string_literal: true

class MergeGroupWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(from_account_id, group_id)
    FeedManager.instance.merge_into_group_account(Group.find(group_id), Account.find(from_account_id))
  rescue ActiveRecord::RecordNotFound
    true
  ensure
    $redis.del("group:#{from_account_id}:regeneration")
  end
end
