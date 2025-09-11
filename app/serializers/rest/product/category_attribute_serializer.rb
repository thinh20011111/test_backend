# frozen_string_literal: true

class REST::Product::CategoryAttributeSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :position

  belongs_to :product_attribute, serializer: REST::Product::ProductAttributeSerializer

  def id
    object.id.to_s
  end
end
