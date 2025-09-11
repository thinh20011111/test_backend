# frozen_string_literal: true

class REST::PostCategoriesSerializer < ActiveModel::Serializer
    attributes :id, :name
    has_many :subcategories, serializer: REST::PostCategoriesSerializer
    belongs_to :parent_category, serializer: REST::PostCategoriesSerializer
    def id
        object.id.to_s
    end
end