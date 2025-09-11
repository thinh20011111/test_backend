# frozen_string_literal: true

class REST::Product::ProductVariantSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :product_id, :title, :price, :compare_at_price, :sku, :position, :option1, :option2, :weight, :weight_unit,
             :inventory_quantity, :old_inventory_quantity, :requires_shipping, :sale_price, :sale_quantity,
             :created_at, :updated_at

  belongs_to :image, serializer: REST::Lightweight::MediaAttachmentSerializer

  def id
    object.id.to_s
  end

end
