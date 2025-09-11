# == Schema Information
#
# Table name: order_items
#
#  id                 :bigint(8)        not null, primary key
#  order_id           :bigint(8)
#  product_variant_id :bigint(8)
#  quantity           :integer
#  price              :float
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
class OrderItem < ApplicationRecord
  belongs_to :order
  belongs_to :product_variant
  after_create :decrement_quantity_product_variant

  def decrement_quantity_product_variant
    product_variant&.decrement!(:inventory_quantity, quantity)
    $redis.watch("product_variant:#{product_variant_id}")

    if product_variant.sale_price.present? && product_variant.sale_quantity.present?
      product_variant&.decrement!(:sale_quantity, quantity)
      $redis.eval(<<~LUA, keys: ["product_variant:#{product_variant_id}"], argv: [quantity])
        local sale_quantity = tonumber(redis.call('hget', KEYS[1], 'sale_quantity')) or 0
        sale_quantity = sale_quantity - tonumber(ARGV[1])
        redis.call('hset', KEYS[1], 'sale_quantity', sale_quantity)
      LUA
    end

    $redis.eval(<<~LUA, keys: ["product_variant:#{product_variant_id}"], argv: [quantity])
      local inventory_quantity = tonumber(redis.call('hget', KEYS[1], 'inventory_quantity'))
      inventory_quantity = inventory_quantity - tonumber(ARGV[1])
      redis.call('hset', KEYS[1], 'inventory_quantity', inventory_quantity)
    LUA

    $redis.unwatch
  end
end
