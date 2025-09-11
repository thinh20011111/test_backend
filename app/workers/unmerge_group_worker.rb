# frozen_string_literal: true

class UnmergeGroupWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(from_account_id, group_id)
    group = Group.find(group_id)
    account = Account.find(from_account_id)
    FeedManager.instance.unmerge_from_group_account(group, account)
    FeedManager.instance.unmerge_from_group(group, account)
    SuggestionManager.instance.unpush_from_group(group, account)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
