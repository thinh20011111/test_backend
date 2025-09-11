# == Schema Information
#
# Table name: orders
#
#  id                  :bigint(8)        not null, primary key
#  account_id          :bigint(8)
#  page_id             :bigint(8)
#  delivery_address_id :bigint(8)
#  shipping_method_id  :bigint(8)
#  delivery_fee        :float
#  subtotal            :float
#  order_total         :float
#  status              :string
#  note                :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  payment_status      :string
#  cancel_reason_id    :bigint(8)
#  allow_rating        :boolean          default(TRUE)
#  payment_time        :datetime
#  shipping_time       :datetime
#  delivered_time      :datetime
#  finish_time         :datetime
#  cancelled_time      :datetime
#  seller_note         :string
#  shipping_code       :string
#  shop_voucher        :string
#  emso_voucher        :string
#  shipping_voucher    :string
#  parent_order_id     :bigint(8)
#
class Order < ApplicationRecord
  belongs_to :account
  include Paginable
  include Cacheable
  after_create :decrement_voucher_used_count
  validates :delivery_address_id, presence: true
  validates :shipping_code, uniqueness: true, allow_blank: true
  enum status: {
    pending: 'pending',
    order_confirmed: 'order_confirmed',
    wait_shipping_units: 'wait_shipping_units',
    shipping_units_picked_up: 'shipping_units_picked_up',
    shipping: 'shipping',
    delivered: 'delivered',
    finish: 'finish',
    cancelled: 'cancelled',
    return: 'return',
  }

  enum payment_status: {
    paid: 'paid',
    unpaid: 'unpaid',
  }

  enum shipping_method_id: [:COD, :VNPAY, :VTCPAY]
  has_many :order_items
  belongs_to :delivery_address, optional: true
  accepts_nested_attributes_for :order_items
  belongs_to :page, class_name: 'Page', foreign_key: 'page_id', optional: true
  has_many :transactions, as: :entity
  belongs_to :cancel_reason, optional: true
  belongs_to :parent_order, class_name: 'Order', optional: true
  has_many :child_orders, class_name: 'Order', foreign_key: 'parent_order_id'
  has_many :refund_requests

  def decrement_voucher_used_count
    update_voucher_usage(shop_voucher)
    update_voucher_usage(emso_voucher) if emso_voucher.present? && parent_order_id.blank?
    update_voucher_usage(shipping_voucher) if shipping_voucher.present? && parent_order_id.blank?
  end

  cache_associated :cancel_reason,
                   :delivery_address,
                   order_items: [product_variant: [:image]],
                   account: [:avatar_media, :avatar_status],
                   page: [:page_categories, :avatar_status, :avatar_media, :avatar_attachment]

  private

  def update_voucher_usage(voucher_code)
    if voucher_code.present?
      voucher = Voucher.find_by(code: voucher_code)
      voucher&.increment!(:used_count)

      $redis.eval(<<~LUA, keys: ["voucher:#{voucher_code}"])
        redis.call('hincrby', KEYS[1], 'used_count', 1)
      LUA
    end
  end
end
