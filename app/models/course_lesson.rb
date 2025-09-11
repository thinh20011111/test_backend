# == Schema Information
#
# Table name: course_lessons
#
#  id                       :bigint(8)        not null, primary key
#  course_chapter_id        :bigint(8)
#  title                    :string           not null
#  ordinal_number           :float
#  lesson_attachments_count :integer          default(0)
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  description_lesson       :string
#
class CourseLesson < ApplicationRecord
  include Paginable
  belongs_to :course_chapter
  has_many :course_lesson_attachments, dependent: :destroy
  validates :title, presence: true, uniqueness: { scope: :course_chapter_id }
  validates :ordinal_number, presence: true
  after_create :increment_lesson_count
  after_destroy :decrement_lesson_count
  def increment_lesson_count
    course_chapter&.increment!(:lesson_count)
  end

  def decrement_lesson_count
    course_chapter&.decrement!(:lesson_count)
  end
end
