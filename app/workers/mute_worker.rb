# frozen_string_literal: true

class MuteWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(account_id, target_account_id)
    FeedManager.instance.clear_from_home(Account.find(account_id), Account.find(target_account_id), :home_friend)
    FeedManager.instance.clear_from_home(Account.find(account_id), Account.find(target_account_id), :home_group)
    FeedManager.instance.clear_from_home(Account.find(account_id), Account.find(target_account_id), :home_page)
    FeedManager.instance.clear_from_home(Account.find(account_id), Account.find(target_account_id), :watch)
    FeedManager.instance.clear_from_home(Account.find(account_id), Account.find(target_account_id), :moment)
    FeedManager.instance.clear_from_home(Account.find(account_id), Account.find(target_account_id), :comment)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
