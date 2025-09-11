# == Schema Information
#
# Table name: series_follows
#
#  id         :bigint(8)        not null, primary key
#  series_id  :bigint(8)        not null
#  account_id :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class SeriesFollow < ApplicationRecord
  after_create :increment_followers_count
  after_destroy :decrement_followers_count
  after_commit :remove_relationship
  belongs_to :series
  belongs_to :account
  include Paginable
  include SeriesInteractions
  def increment_followers_count
    series&.increment!(:followers_count)
  end

  def decrement_followers_count
    series&.decrement!(:followers_count)
  end

  def remove_relationship
    Rails.cache.delete_matched("series_relationships:#{account_id}:#{series_id}")
  end
end
