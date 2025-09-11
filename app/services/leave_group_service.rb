# frozen_string_literal: true

class LeaveGroupService < BaseService
  include Redisable

  def call(group, account)
    GroupAccount.where(group: group, account_id: account.id).destroy_all
    GroupInvitation.where(group: group, target_account_id: account.id).destroy_all
    Status.where(account: account, group: group, visibility: :pending, in_reply_to_id: nil).destroy_all
    Status.where(group: group, in_reply_to_id: nil).select(:id).find_in_batches(batch_size: 200) do |statuses|
      ids = statuses.pluck(:id)
      home_group_key = FeedManager.instance.key(:home_group, account.id)
      group_key = FeedManager.instance.key(:group, account.id)
      redis.zrem(home_group_key, ids)
      redis.zrem(group_key, ids)
      Distribution.where(key: home_group_key, entity_id: ids).delete_all
      Distribution.where(key: group_key, entity_id: ids).delete_all
    end
  end
end
