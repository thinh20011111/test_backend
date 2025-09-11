# frozen_string_literal: true

class REST::Marketplace::BundleDealSerializer < ActiveModel::Serializer
  attributes :id, :account_id, :name, :start_time, :end_time, :bundle_deal_type, :purchase_limit, :status,
             :tier_1, :tier_2, :tier_3, :product_ids, :created_at, :updated_at

  belongs_to :page, serializer: REST::Lightweight::PageSerializer
  has_many :products, serializer: REST::Product::ProductSearchSerializer

  def id
    object.id.to_s
  end

  def account_id
    object.id.to_s
  end

  def products
    Product.where(id: object.product_ids)
  end
end
