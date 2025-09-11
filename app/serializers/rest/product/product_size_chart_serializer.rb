# frozen_string_literal: true

class REST::Product::ProductSizeChartSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title
  has_many :product_image_attachments, serializer: REST::Product::ProductImageAttachmentSerializer
  belongs_to :product_category, serializer: REST::Product::DetailProductCategoriesSerializer

  def id
    object.id.to_s
  end
end
