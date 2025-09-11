# frozen_string_literal: true

class REST::Product::SaleProductVariantSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :flash_sale_id, :product_variant_id, :sale_price, :sale_quantity

  def id
    object.id.to_s
  end
end
