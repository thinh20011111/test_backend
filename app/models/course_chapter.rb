# == Schema Information
#
# Table name: course_chapters
#
#  id             :bigint(8)        not null, primary key
#  course_id      :bigint(8)
#  title          :string           not null
#  ordinal_number :float
#  lesson_count   :integer          default(0)
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#
class CourseChapter < ApplicationRecord
  include Paginable
  include PgSearch::Model
  include CourseInteractions
  include Cacheable
  pg_search_scope :search_by_title, against: :title, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  belongs_to :course
  validates :title, presence: true, uniqueness: { scope: :course_id }
  validates :ordinal_number, presence: true
  has_many :course_lessons, dependent: :destroy
end
