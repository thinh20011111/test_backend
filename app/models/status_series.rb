# == Schema Information
#
# Table name: status_series
#
#  id         :bigint(8)        not null, primary key
#  series_id  :bigint(8)        not null
#  status_id  :bigint(8)        not null
#  order      :float            default(0.0)
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class StatusSeries < ApplicationRecord
  include Paginable

  belongs_to :series
  belongs_to :status

  after_create :increment_cache_counters
  after_destroy :decrement_cache_counters

  validates :status_id, uniqueness: { scope: :series_id }

  def increment_cache_counters
    series&.increment!('media_count')
    series&.update(last_status_at: Time.now.utc)
  end

  def decrement_cache_counters
    series&.decrement!('media_count')
  end
end
