# == Schema Information
#
# Table name: friendship_requests
#
#  id                :bigint(8)        not null, primary key
#  account_id        :bigint(8)        not null
#  target_account_id :bigint(8)        not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  status            :string
#
class FriendshipRequest < ApplicationRecord
  include Paginable
  include Cacheable
  include RelationshipCacheable
  include RateLimitable
  enum status: {
    pending: 'Pending',
    rejected: 'Rejected',
    approved: 'Approved',
  }
  after_commit :remove_relationship_cache
  after_create :remove_suggest_friendship

  rate_limit by: :account, family: :follows
  # validates :account_id, uniqueness: { scope: :target_account_id }, allow_blank: true
  belongs_to :account
  belongs_to :target_account, class_name: 'Account'
  has_one :notification, as: :activity, dependent: :destroy

  def remove_relationship_cache
    Rails.cache.delete_matched("relationship:#{account_id}:#{target_account_id}")
    Rails.cache.delete_matched("relationship:#{target_account_id}:#{account_id}")
  end

  def remove_suggest_friendship
    SuggestionManager.instance.unpush_from_suggestion(account, target_account, 'friendship')
    SuggestionManager.instance.unpush_from_suggestion(target_account, account, 'friendship')
  end
end
