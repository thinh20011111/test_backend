# == Schema Information
#
# Table name: course_followers
#
#  id         :bigint(8)        not null, primary key
#  course_id  :bigint(8)
#  account_id :bigint(8)
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class CourseFollower < ApplicationRecord
  after_create :increment_followers_count
  after_destroy :decrement_followers_count
  after_commit :remove_relationship
  belongs_to :course
  belongs_to :account
  include Paginable
  def increment_followers_count
    course&.increment!(:followers_count)
  end

  def decrement_followers_count
    course&.decrement!(:followers_count)
  end

  def remove_relationship
    Rails.cache.delete_matched("course_relationship:#{account_id}:#{course_id}")
  end

end
