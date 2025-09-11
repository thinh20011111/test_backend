# == Schema Information
#
# Table name: page_feedbacks
#
#  id         :bigint(8)        not null, primary key
#  account_id :bigint(8)        not null
#  page_id    :bigint(8)        not null
#  content    :text
#  rating     :float
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class PageFeedback < ApplicationRecord
  belongs_to :page
  belongs_to :account

  after_create :increment_cache_counters
  after_destroy :decrement_cache_counters

  def increment_cache_counters
    page&.increment!('review_count')
  end

  def decrement_cache_counters
    page&.decrement!('review_count')
  end
end
