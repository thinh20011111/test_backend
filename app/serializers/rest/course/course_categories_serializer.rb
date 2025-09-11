# frozen_string_literal: true

class REST::Course::CourseCategoriesSerializer < ActiveModel::Serializer
  attributes :id, :text
  has_many :subcategories, serializer: REST::Course::CategoriesSerializer
  belongs_to :parent_category, serializer: REST::Course::CategoriesSerializer
  def id
    object.id.to_s
  end
end
