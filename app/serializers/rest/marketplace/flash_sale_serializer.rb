# frozen_string_literal: true

class REST::Marketplace::FlashSaleSerializer < ActiveModel::Serializer
  attributes :id, :account_id, :status, :active, :created_at, :updated_at

  belongs_to :page, serializer: REST::Lightweight::PageSerializer
  belongs_to :campaign, serializer: REST::Marketplace::CampaignSerializer
  has_many :sale_product_variants, serializer: REST::Product::SaleProductVariantSerializer

  def id
    object.id.to_s
  end

  def page_id
    object.page_id.to_s
  end

  def account_id
    object.account_id.to_s
  end
end
