# frozen_string_literal: true

class UnmergeStatusGroupWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'pull'

  def perform(from_account_id, into_account_id, group_id)
    group = Group.find(group_id)
    unless group.group_accounts.where(account_id: from_account_id, role: :admin).exists?
      from_account = Account.find(from_account_id)
      into_account = Account.find(into_account_id)
      FeedManager.instance.clear_from_home(from_account, into_account, :group)
      FeedManager.instance.clear_from_home(from_account, into_account, "group:#{group_id}")
      FeedManager.instance.unmerge_from_group(group, into_account)
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
