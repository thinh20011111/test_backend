# frozen_string_literal: true

class REST::Marketplace::OrderItemSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :order_id, :quantity

  belongs_to :product_variant, serializer: REST::Product::ProductVariantSerializer
  def id
    object.id.to_s
  end

  def order_id
    object.order_id.to_s
  end
end
