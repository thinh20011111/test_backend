# == Schema Information
#
# Table name: course_participants
#
#  id         :bigint(8)        not null, primary key
#  account_id :bigint(8)
#  course_id  :bigint(8)
#  price      :float            default(0.0)
#  created_at :datetime
#  updated_at :datetime
#
class CourseParticipant < ApplicationRecord
  belongs_to :course
  belongs_to :account
  after_create :increment_participants_count
  after_commit :remove_relationship
  include Paginable

  def increment_participants_count
    course&.increment!(:participants_count)
  end

  def remove_relationship
    Rails.cache.delete_matched("course_relationship:#{account_id}:#{course_id}")
  end
end
