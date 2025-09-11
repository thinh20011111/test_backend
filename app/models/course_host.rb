# == Schema Information
#
# Table name: course_hosts
#
#  id            :bigint(8)        not null, primary key
#  course_id     :bigint(8)        not null
#  account_id    :bigint(8)        not null
#  page_owner_id :bigint(8)
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
class CourseHost < ApplicationRecord
  include Paginable
  after_commit :remove_relationship
  belongs_to :account
  belongs_to :course
  belongs_to :page_owner, class_name: 'Page', foreign_key: 'page_owner_id', optional: true

  def remove_relationship
    Rails.cache.delete_matched("course_relationship:#{account_id}:#{course_id}")
  end
end
