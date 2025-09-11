# == Schema Information
#
# Table name: recruit_followers
#
#  id         :bigint(8)        not null, primary key
#  recruit_id :bigint(8)
#  account_id :bigint(8)
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class RecruitFollower < ApplicationRecord
  after_create :increment_followers_count
  after_destroy :decrement_followers_count
  after_commit :remove_relationship
  belongs_to :recruit
  belongs_to :account
  include Paginable
  def increment_followers_count
    recruit&.increment!(:followers_count)
    $redis.zadd("recruit_follower:#{recruit_id}", Time.now.to_i, account_id)
  end

  def decrement_followers_count
    recruit&.decrement!(:followers_count)
    $redis.zrem("recruit_follower:#{recruit_id}", account_id)
  end

  def remove_relationship
    Rails.cache.delete_matched("recruit_relationships:#{account_id}:#{recruit_id}")
  end
end
