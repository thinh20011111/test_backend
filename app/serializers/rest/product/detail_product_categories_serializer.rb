# frozen_string_literal: true

class REST::Product::DetailProductCategoriesSerializer < ActiveModel::Serializer
  attributes :id, :text, :icon, :parent_category_id, :has_children, :level
  
  def level
    if object.parent_tree.blank?
      1
    else
      object.parent_tree.length + 1
    end
  end
  
  has_many :category_attributes, serializer: REST::Product::CategoryAttributeSerializer
  attributes :parent_tree

  def parent_tree
    ProductCategory.where(id: object.parent_tree).select(:id, :text, :parent_category_id, :has_children, :parent_tree, :icon)
  end
  # def id
  #   object.id.to_s
  # end

  # def category_attributes
  #   object.category_attributes.order(position: :asc)
  # end

  # def parent_category_id
  #   object.parent_category_id.to_s
  # end
end
