# frozen_string_literal: true

class REST::Product::ProductCategoriesSerializer < ActiveModel::Serializer
  attributes :id, :text, :icon, :parent_category_id, :has_children, :level, :parent_tree

  def level
    if object.parent_tree.blank?
      1
    else
      object.parent_tree.length + 1
    end
  end

  has_many :category_attributes, serializer: REST::Product::CategoryAttributeSerializer

  def id
    object.id.to_s
  end

  def category_attributes
    object.category_attributes.reorder(position: :asc)
  end

  def parent_category_id
    object.parent_category_id.to_s
  end
end
