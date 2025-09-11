# frozen_string_literal: true

class REST::Product::ProductImageAttachmentSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :product_id, :created_at, :updated_at
  belongs_to :attachment, serializer: REST::Lightweight::MediaAttachmentSerializer

  def id
    object.id.to_s
  end

  def product_id
    object.product_id.to_s
  end
end
