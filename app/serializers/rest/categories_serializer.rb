# frozen_string_literal: true

class REST::CategoriesSerializer < ActiveModel::Serializer
  attributes :id, :text, :icon, :category_type

  def id
    object.id.to_s
  end
end
