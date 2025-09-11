# == Schema Information
#
# Table name: product_variants
#
#  id                     :bigint(8)        not null, primary key
#  product_id             :bigint(8)
#  title                  :string           not null
#  price                  :float            not null
#  compare_at_price       :float
#  sku                    :string
#  position               :integer          not null
#  option1                :string
#  option2                :string
#  weight                 :float
#  weight_unit            :string
#  inventory_quantity     :integer          not null
#  old_inventory_quantity :integer          not null
#  image_id               :bigint(8)
#  requires_shipping      :boolean
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  sale_price             :float
#  sale_quantity          :integer
#
class ProductVariant < ApplicationRecord
  belongs_to :product, optional: true
  belongs_to :image, class_name: 'MediaAttachment', foreign_key: 'image_id', optional: true
  after_save :update_inventory_quantity_redis

  def update_inventory_quantity_redis
    $redis.multi do
      $redis.hsetnx("product_variant:#{id}", 'sale_quantity', sale_quantity)
      $redis.hsetnx("product_variant:#{id}", 'inventory_quantity', inventory_quantity)
      $redis.hmset("product_variant:#{id}",
                          'product_variant_id', id,
                          'product_id', product_id,
                          'price', price,
                          'sale_price', sale_price)
    end

    current_sale_quantity = $redis.hget("product_variant:#{id}", 'sale_quantity')
    if current_sale_quantity.blank? && sale_quantity.present?
      $redis.hset("product_variant:#{id}", 'sale_quantity', sale_quantity)
    end

    current_inventory_quantity = $redis.hget("product_variant:#{id}", 'inventory_quantity')
    if current_inventory_quantity.blank? && inventory_quantity.present?
      $redis.hset("product_variant:#{id}", 'inventory_quantity', inventory_quantity)
    end
  end
end
