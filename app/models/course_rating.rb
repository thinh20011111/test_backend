# == Schema Information
#
# Table name: course_ratings
#
#  id         :bigint(8)        not null, primary key
#  course_id  :bigint(8)
#  account_id :bigint(8)
#  comment_id :bigint(8)
#  rating     :integer
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class CourseRating < ApplicationRecord
  include Paginable
  belongs_to :account
  belongs_to :course
  belongs_to :comment, class_name: 'Status', foreign_key: 'comment_id', optional: true
  validates :account_id, uniqueness: { scope: :course_id }
  enum rating: %w(1 2 3 4 5), _suffix: :rating

  after_create :increment_course_rating
  after_update :recalculation_course_rating
  before_destroy :decrement_course_rating

  def increment_course_rating
    course&.increment!(:rating_count)
    course&.increment!(:rating_sum, attributes['rating'].to_i)
    point = course.rating_sum.to_f / course.rating_count
    course.update!(rating: point.round(1))
  end

  def decrement_course_rating
    course&.decrement!(:rating_count)
    if course.rating_count.zero?
      course.update!(rating: 0, rating_sum: 0)
    else
      course&.decrement!(:rating_sum, attributes['rating'].to_i)
      point = course.rating_sum.to_f / course.rating_count
      course.update!(rating: point.round(1), rating_sum: course.rating_sum, rating_count: course.rating_count)
    end
  end

  def recalculation_course_rating
    if course.rating_count.zero?
      course.update!(rating: 0, rating_sum: 0)
    end
    tmp = attributes['rating'].to_i - rating_before_last_save.to_i
    course&.increment!(:rating_sum, tmp)
    point = course.rating_sum.to_f / course.rating_count
    course.update!(rating: point.round(1))
  end
end
