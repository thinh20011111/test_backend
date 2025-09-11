# frozen_string_literal: true

class REST::Product::ProductAttributeInformationSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :product_attribute_id, :name, :value, :unit, :position

  def id
    object.id.to_s
  end

  def product_attribute_id
    object.product_attribute_id.to_s
  end

  def position
    CategoryAttribute.find_by(product_category_id: object.product.product_category_id, product_attribute_id: object.product_attribute_id)&.position
  end
end