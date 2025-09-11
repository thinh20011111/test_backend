# == Schema Information
#
# Table name: project_followers
#
#  id         :bigint(8)        not null, primary key
#  project_id :bigint(8)
#  account_id :bigint(8)
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class ProjectFollower < ApplicationRecord
  after_commit :remove_relationship
  belongs_to :project
  belongs_to :account
  after_create :increment_followers_count
  after_destroy :decrement_followers_count

  include Paginable

  def increment_followers_count
    project&.increment!(:followers_count)
    $redis.zadd("project_follower:#{project_id}", Time.now.to_i, account_id)
  end

  def decrement_followers_count
    project&.decrement!(:followers_count)
    $redis.zrem("project_follower:#{project_id}", account_id)
  end

  def remove_relationship
    Rails.cache.delete_matched("project_relationship:#{account_id}:#{project_id}")
  end
end
