# frozen_string_literal: true

class REST::Marketplace::RefundRequestSerializer < ActiveModel::Serializer
  attributes :id, :status, :shop_comfirm, :buyer_description, :shop_description, :created_at, :updated_at

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :order, serializer: REST::Marketplace::OrderSerializer
  has_one :media, serializer: REST::MediaAttachmentSerializer
  has_one :image_1, serializer: REST::MediaAttachmentSerializer
  has_one :image_2, serializer: REST::MediaAttachmentSerializer
  has_one :image_3, serializer: REST::MediaAttachmentSerializer

  def id
    object.id.to_s
  end
end
