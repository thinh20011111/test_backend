# frozen_string_literal: true

class REST::Marketplace::ItemSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :quantity
  belongs_to :product_variant, serializer: REST::Product::ProductVariantSerializer

  def id
    object.id.to_s
  end
end
