# == Schema Information
#
# Table name: cart_items
#
#  id                 :bigint(8)        not null, primary key
#  shopping_cart_id   :bigint(8)
#  product_variant_id :bigint(8)
#  page_id            :bigint(8)
#  quantity           :integer
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
class CartItem < ApplicationRecord
  belongs_to :shopping_cart
  belongs_to :product_variant
  belongs_to :page, class_name: 'Page', foreign_key: 'page_id', optional: true

end
