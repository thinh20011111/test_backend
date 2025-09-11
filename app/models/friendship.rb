# == Schema Information
#
# Table name: friendships
#
#  id                :bigint(8)        not null, primary key
#  account_id        :bigint(8)        not null
#  target_account_id :bigint(8)        not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
class Friendship < ApplicationRecord
  include Paginable
  include RelationshipCacheable
  include RateLimitable

  after_create :increment_cache_counters
  after_destroy :decrement_cache_counters

  rate_limit by: :account, family: :follows
  validates :account_id, uniqueness: { scope: :target_account_id }
  belongs_to :account
  belongs_to :target_account, class_name: 'Account'

  def increment_cache_counters
    account&.increment_count!(:friends_count)
    # FriendshipSuggestionService.new.call(account)
    SuggestionManager.instance.unpush_from_suggestion(account, target_account, 'friendship')
    $redis.zadd("account_friend:#{target_account_id}", Time.now.to_i, account_id)
    $redis.zadd("account_friend:#{account_id}", Time.now.to_i, target_account_id)
  end

  def decrement_cache_counters
    account&.decrement_count!(:friends_count)
    PageInvitation.where(account: account, target_account: target_account, status: :pending).or(PageInvitation.where(account: target_account, target_account: account, status: :pending)).destroy_all
    PageInvitationFollow.where(account: account, target_account: target_account, status: :pending).or(PageInvitationFollow.where(account: target_account, target_account: account, status: :pending)).destroy_all
    GroupInvitation.where(account: account, target_account: target_account, status: :pending).or(GroupInvitation.where(account: target_account, target_account: account, status: :pending)).destroy_all
    EventInvitation.where(account: account, target_account: target_account, status: :pending).or(EventInvitation.where(account: target_account, target_account: account, status: :pending)).destroy_all
    EventInvitationHost.where(account: account, target_account: target_account, status: :pending).or(EventInvitationHost.where(account: target_account, target_account: account, status: :pending)).destroy_all
    $redis.zrem("account_friend:#{target_account_id}", account_id)
    $redis.zrem("account_friend:#{account_id}", target_account_id)
  end
end
