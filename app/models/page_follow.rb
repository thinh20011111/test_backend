# == Schema Information
#
# Table name: page_follows
#
#  id         :bigint(8)        not null, primary key
#  account_id :bigint(8)        not null
#  page_id    :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class PageFollow < ApplicationRecord
  include Paginable
  include Cacheable
  belongs_to :page
  belongs_to :account

  after_create :increment_cache_counters
  after_destroy :decrement_cache_counters

  validates :account_id, uniqueness: { scope: :page_id }

  def increment_cache_counters
    page&.increment!('follow_count')
    page.sync_marketplace
  end

  def decrement_cache_counters
    page&.decrement!('follow_count')
    page.sync_marketplace
  end
end
