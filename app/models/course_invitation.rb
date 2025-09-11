# == Schema Information
#
# Table name: course_invitations
#
#  id                :bigint(8)        not null, primary key
#  account_id        :bigint(8)        not null
#  course_id         :bigint(8)        not null
#  target_account_id :bigint(8)        not null
#  status            :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
class CourseInvitation < ApplicationRecord
  include Paginable
  after_commit :remove_relationship
  enum status: {
    pending: 'Pending',
    rejected: 'Rejected',
    approved: 'Approved',
  }
  belongs_to :account
  belongs_to :target_account, class_name: 'Account', optional: true
  belongs_to :course

  def remove_relationship
    Rails.cache.delete_matched("course_relationship:#{target_account_id}:#{course_id}")
  end
end
