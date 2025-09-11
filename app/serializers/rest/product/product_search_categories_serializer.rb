# frozen_string_literal: true

class REST::Product::ProductSearchCategoriesSerializer < ActiveModel::Serializer
  attributes :id, :text, :icon, :parent_category_id, :level
  attribute :parents, if: :has_parent?

  def level
    object.parent_tree.length + 1
  end

  def parent_category_id
    object.parent_category_id.to_s
  end

  def has_parent?
    instance_options[:parents]
  end

  def parents
    instance_options[:parents].select {|el| object.parent_tree.include?(el.id.to_s)}
  end
end
