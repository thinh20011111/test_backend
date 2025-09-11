# == Schema Information
#
# Table name: group_accounts
#
#  id                     :bigint(8)        not null, primary key
#  group_id               :bigint(8)        not null
#  account_id             :bigint(8)        not null
#  write_permissions      :boolean          default(FALSE), not null
#  role                   :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  requires_post_approval :boolean          default(TRUE)
#  added_by_id            :bigint(8)
#  follow                 :boolean          default(TRUE)
#
class GroupAccount < ApplicationRecord
  include Paginable
  include AccountSync
  self.ignored_columns = ['unread_count']
  # : todo : enum: 1,2,3,4,5...
  enum role: {
    admin: 'admin',
    moderator: 'moderator',
    member: 'member',
  }

  belongs_to :group
  belongs_to :account
  belongs_to :added_by, class_name: 'Account', optional: true

  has_many :friendships, class_name: 'Friendship', foreign_key: :account_id, primary_key: 'account_id'

  validates :account_id, uniqueness: { scope: :group_id }

  after_commit :remove_relationship_cache
  after_create :increment_member_count
  after_create :add_member
  after_destroy :decrement_member_count
  after_destroy :remove_member

  private

  def remove_relationship_cache
    Rails.cache.delete_matched("group_relationship:#{account_id}:#{group_id}")
    Rails.cache.delete_matched("group_account_relationship:#{group_id}:#{account_id}")
    Rails.cache.delete_matched("group_account-#{group_id}-#{account_id}")
  end

  def increment_member_count
    group&.increment!(:member_count)
    SuggestionManager.instance.unpush_from_suggestion(account, group, 'group')
    # GroupSuggestionService.new.call(group)
    MergeGroupWorker.perform_async(account.id, group.id)
    if $redis.exists?("group_member:#{group_id}")
      $redis.zadd("group_member:#{group_id}", Time.now.to_i, account_id)
    else
      members = GroupAccount.where(group_id: group_id).pluck(:account_id)
      timestamp = Time.now.to_i
      entries = members.map { |id| [timestamp, id] }.flatten
      $redis.zadd("group_member:#{group_id}", *entries)
    end
  end

  def decrement_member_count
    group&.decrement!(:member_count)
    # GroupSuggestionService.new.call(group)
    UnmergeGroupWorker.perform_async(account.id, group.id)
    $redis.zrem("group_member:#{group_id}", account_id)
  end

  def add_member
    if role == 'admin'
      role_chat = 'owner'
      payload = {
        "teamId": group_id.to_s, "members": [{ "userId": account_id.to_s, "roles": [role_chat] }]
      }
      sync_api_chat(payload, group.account, 'add_team_member')
    end
  end

  def remove_member
    if role == 'admin'
      payload = {
        "teamId": group_id.to_s,
        "userId": account_id.to_s,
      }
      sync_api_chat(payload, group.account, 'remove_team_member')
    end
  end
end
