# frozen_string_literal: true

class MergePageWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(page_id, into_account_id)
    FeedManager.instance.merge_into_home_from_page(Page.find(page_id), Account.find(into_account_id))
    FeedManager.instance.merge_into_watch_from_page(Page.find(page_id), Account.find(into_account_id))
  rescue ActiveRecord::RecordNotFound
    true
  ensure
    $redis.del("account:#{into_account_id}:regeneration")
  end
end
