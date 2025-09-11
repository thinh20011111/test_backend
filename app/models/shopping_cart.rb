# == Schema Information
#
# Table name: shopping_carts
#
#  id            :bigint(8)        not null, primary key
#  account_id    :bigint(8)
#  product_count :integer          default(0)
#  total_count   :integer          default(0)
#  subtotal      :float            default(0.0)
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
class ShoppingCart < ApplicationRecord
  include Paginable
  validates :account_id, uniqueness: true, presence: true
  belongs_to :account
  has_many :cart_items, dependent: :destroy
end
