# == Schema Information
#
# Table name: flash_sales
#
#  id          :bigint(8)        not null, primary key
#  account_id  :bigint(8)        not null
#  page_id     :bigint(8)        not null
#  campaign_id :bigint(8)        not null
#  product_ids :bigint(8)        default([]), is an Array
#  status      :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  active      :boolean          default(TRUE)
#
class FlashSale < ApplicationRecord
  include Paginable
  include Cacheable
  include PgSearch::Model
  belongs_to :account, optional: true
  belongs_to :page, optional: true
  belongs_to :campaign, optional: true
  has_many :sale_product_variants, dependent: :destroy
  accepts_nested_attributes_for :sale_product_variants
  validates :campaign_id, uniqueness: { scope: :page_id }, on: :create
  enum status: {
    upcoming: 'upcoming',
    now: 'now',
    past: 'past',
  }
end
