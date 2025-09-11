# == Schema Information
#
# Table name: course_categories
#
#  id                 :bigint(8)        not null, primary key
#  text               :string
#  parent_category_id :bigint(8)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
class CourseCategory < ApplicationRecord
  include Cacheable
  has_many :subcategories, class_name: 'CourseCategory', foreign_key: 'parent_category_id', dependent: :destroy
  belongs_to :parent_category, class_name: 'CourseCategory', optional: true
  has_many :courses
end
