# frozen_string_literal: true

class REST::Marketplace::OrderSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :account_id, :shipping_method_id, :delivery_fee, :note, :subtotal, :order_total, :status, :payment_status, :seller_note, :shipping_code,
             :created_at, :updated_at, :allow_rating, :payment_time, :shipping_time, :delivered_time, :finish_time, :cancelled_time,
             :shop_voucher, :emso_voucher, :shipping_voucher

  belongs_to :page, serializer: REST::Lightweight::PageSerializer
  belongs_to :delivery_address, serializer: REST::Marketplace::DeliveryAddressSerializer
  has_many :order_items, serializer: REST::Marketplace::OrderItemSerializer
  belongs_to :cancel_reason, serializer: REST::Marketplace::CancelReasonSerializer
  has_many :child_orders, serializer: REST::Marketplace::OrderSerializer

  def id
    object.id.to_s
  end

  def account_id
    object.account_id.to_s
  end
end
