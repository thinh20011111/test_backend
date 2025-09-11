# frozen_string_literal: true

class LockAccountWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  include Redisable

  def perform(account_id)
    account = Account.find(account_id)
    Distribution.where(entity_type: 'Status', entity_id: account.statuses.select(:id)).find_each do |distribution|
      redis.zrem(distribution.key, distribution.entity_id)
    end
    Distribution.where(entity_type: 'Status', entity_id: account.statuses.select(:id)).delete_all

    Distribution.where(entity_type: 'Account', entity_id: account_id).find_each do |group_distribution|
      redis.zrem(group_distribution.key, group_distribution.entity_id)
    end
    Distribution.where(entity_type: 'Account', entity_id: account_id).delete_all

    SearchHistory.where(entity_type: 'Account', entity_id: account_id).delete_all
  rescue ActiveRecord::RecordNotFound
    true
  end
end
