# == Schema Information
#
# Table name: page_likes
#
#  id         :bigint(8)        not null, primary key
#  account_id :bigint(8)        not null
#  page_id    :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class PageLike < ApplicationRecord
  include Paginable
  include Cacheable
  belongs_to :page
  belongs_to :account

  after_create :increment_cache_counters
  after_destroy :decrement_cache_counters

  validates :account_id, uniqueness: { scope: :page_id }

  def increment_cache_counters
    # page&.increment!('like_count')
    # PageSuggestionService.new.call(page)
    # if $redis.exists?("page_like:#{page_id}")
    #   $redis.zadd("page_like:#{page_id}", Time.now.to_i, account_id)
    # else
    #   account_ids = PageLike.where(page_id: page_id).pluck(:account_id)
    #   timestamp = Time.now.to_i
    #   entries = account_ids.map.with_index { |id, i| [timestamp + i, id] }.flatten
    #   $redis.zadd("page_like:#{page_id}", *entries)
    # end
  end

  def decrement_cache_counters
    # page&.decrement!('like_count')
    # PageSuggestionService.new.call(page)
    # $redis.zrem("page_like:#{page_id}", account_id)
  end
end
