# frozen_string_literal: true

class REST::PageMomentSerializer < ActiveModel::Serializer
  attributes :id, :title, :username, :location, :follow_count, :rating_product_count, :earn_money, :identity_verification,
             :certified, :like_count, :follow_count, :products_count, :rating, :page_type, :page_purpose, :shop_mall, :status,
             :page_status_alerts_count, :count_approval_products, :approval_time, :count_return_products, :pending_identity, :count_report

  has_one :avatar_media, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer
  def id
    object.id.to_s
  end

end
