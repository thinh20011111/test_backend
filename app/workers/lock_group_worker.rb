# frozen_string_literal: true

class LockGroupWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  include Redisable

  def perform(group_id)
    group = Group.find(group_id)
    Distribution.where(entity_type: 'Status', entity_id: group.statuses.select(:id)).find_each do |distribution|
      redis.zrem(distribution.key, distribution.entity_id)
    end
    Distribution.where(entity_type: 'Status', entity_id: group.statuses.select(:id)).delete_all

    Distribution.where(entity_type: 'Group', entity_id: group_id).find_each do |group_distribution|
      redis.zrem(group_distribution.key, group_distribution.entity_id)
    end
    Distribution.where(entity_type: 'Group', entity_id: group_id).delete_all

    SearchHistory.where(entity_type: 'Group', entity_id: group_id).delete_all
    # group_accounts = Account.where(id: group.group_accounts.select(:account_id))
    # group_accounts.each do |account|
    #   FeedManager.instance.unmerge_from_group_account(group, account)
    #   FeedManager.instance.unmerge_from_group(group ,account)
    # end

    # suggestion_manager = SuggestionManager.instance
    # Account.find_each(batch_size: 1000) do |account|
    #   suggestion_manager.unpush_from_group(group, account)
    #   suggestion_manager.unpush_from_suggestion(account, group, 'group')
    # end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
