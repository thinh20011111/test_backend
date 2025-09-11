# == Schema Information
#
# Table name: event_accounts
#
#  id          :bigint(8)        not null, primary key
#  account_id  :bigint(8)        not null
#  event_id    :bigint(8)        not null
#  status      :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  added_by_id :bigint(8)
#
class EventAccount < ApplicationRecord
  include Paginable
  after_create :increment_cache_counters
  after_destroy :decrement_cache_counters
  after_update :update_cache_counters
  after_commit :remove_relationship
  enum status:  {
    going: 'going',
    maybe: 'maybe',
    interested: 'interested',
  }, _suffix: :event_type
  validates :account_id, uniqueness: { scope: :event_id }
  belongs_to :event
  belongs_to :account
  belongs_to :added_by, class_name: 'Account', optional: true

  def increment_cache_counters
    event&.increment!("users_#{status}_count".to_s)
    $redis.zadd("event_account:#{event_id}", Time.now.to_i, account_id)
  end

  def decrement_cache_counters
    event&.decrement!("users_#{status}_count".to_s)
    $redis.zrem("event_account:#{event_id}", account_id)
  end

  def update_cache_counters
    old_field = "users_#{status_before_last_save}_count"
    event&.decrement!(old_field)
    field = "users_#{status}_count"
    event&.increment!(field)
  end

  def remove_relationship
    Rails.cache.delete_matched("event_relationship:#{account_id}:#{event_id}")
  rescue => e
    Rails.logger.error "Cache deletion failed for event_relationship:#{account_id}:#{event_id} - Error: #{e.message}"
  end
end
