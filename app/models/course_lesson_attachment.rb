# == Schema Information
#
# Table name: course_lesson_attachments
#
#  id               :bigint(8)        not null, primary key
#  course_lesson_id :bigint(8)
#  attachment_id    :bigint(8)
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
class CourseLessonAttachment < ApplicationRecord
  belongs_to :course_lesson
  belongs_to :attachment, class_name: 'MediaAttachment', foreign_key: 'attachment_id', optional: true
  after_create :increment_lesson_attachments_count
  after_destroy :decrement_lesson_attachments_count
  after_commit :remove_relationship
  def increment_lesson_attachments_count
    course_lesson&.increment!(:lesson_attachments_count)
    if attachment&.video?
      course_lesson&.course_chapter&.course&.increment!(:video_counts)
    end
  end

  def decrement_lesson_attachments_count
    course_lesson&.decrement!(:lesson_attachments_count)
    if attachment&.video?
      course_lesson&.course_chapter&.course&.decrement!(:video_counts)
    end
  end

  def remove_relationship
    Rails.cache.delete_matched("course_relationships:#{course_lesson&.course_chapter&.course&.account_id}:#{course_lesson&.course_chapter&.course&.id}")
  end
end
