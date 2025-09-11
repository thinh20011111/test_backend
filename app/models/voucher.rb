# == Schema Information
#
# Table name: vouchers
#
#  id                         :bigint(8)        not null, primary key
#  page_id                    :bigint(8)
#  account_id                 :bigint(8)
#  title                      :string           not null
#  code                       :string           not null
#  start_time                 :datetime         not null
#  end_time                   :datetime         not null
#  display_voucher_early      :boolean
#  start_save_time            :datetime
#  voucher_type               :string           not null
#  reward_type                :string           not null
#  discount_type              :string           not null
#  amount                     :integer          not null
#  maximum_discount_price     :integer
#  minimum_basket_price       :integer          not null
#  usage_quantity             :integer          not null
#  max_distribution_per_buyer :integer          not null
#  display_setting            :string           not null
#  applicable_products        :string           not null
#  product_ids                :bigint(8)        default([]), is an Array
#  used_count                 :integer          default(0), not null
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#
class Voucher < ApplicationRecord
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_code_and_title, against: [:code, :title], ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  include Cacheable
  include VoucherInteractions
  belongs_to :page, optional: true
  belongs_to :account
  validates :code, uniqueness: true, presence: true
  enum voucher_type: {
    shop_voucher: 'shop_voucher',
    product_voucher: 'product_voucher',
    new_buyer_voucher: 'new_buyer_voucher',
    repeat_buyer_voucher: 'repeat_buyer_voucher',
    private_voucher: 'private_voucher',
    live_voucher: 'live_voucher',
    shipping_voucher: 'shipping_voucher',
    emso_voucher: 'emso_voucher',
  }
  enum reward_type: {
    discount: 'discount',
    cashback: 'cashback',
  }
  enum discount_type: {
    fix_amount: 'fix_amount',
    by_percentage: 'by_percentage',
  }
  enum display_setting: {
    display_on_all_pages: 'display_on_all_pages',
    to_be_shared_through_voucher_code: 'to_be_shared_through_voucher_code',
  }
  enum applicable_products: {
    all_products: 'all_products',
    specific_products: 'specific_products',
  }
end
