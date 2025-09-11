# frozen_string_literal: true

class REST::Product::ParentCategoriesSerializer < ActiveModel::Serializer
  attributes :id, :text, :icon, :parent_category_id, :has_children, :level
  
  def level
    if object.parent_tree.blank?
      1
    else
      object.parent_tree.length + 1
    end
  end
  
  has_many :parent_tree, each_serializer: REST::Product::ParentCategoriesSerializer

end
