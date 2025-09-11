# frozen_string_literal: true

class REST::Page::ShopMallSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :shop_mall, :status, :avatar_media, :products_count

  def id
    object.id.to_s
  end

  def avatar_media
    if object.place_id.nil?
      REST::Lightweight::MediaAttachmentWithoutStatusSerializer.new(object.avatar_media) unless object.avatar_media.nil?
    else
      REST::Lightweight::MediaAttachmentWithoutStatusSerializer.new(object.avatar_attachment) unless object.avatar_attachment.nil?
    end
  end
end
