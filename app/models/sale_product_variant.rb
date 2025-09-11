# == Schema Information
#
# Table name: sale_product_variants
#
#  id                 :bigint(8)        not null, primary key
#  flash_sale_id      :bigint(8)        not null
#  product_variant_id :bigint(8)        not null
#  sale_price         :float
#  sale_quantity      :integer
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  active             :boolean          default(FALSE)
#
class SaleProductVariant < ApplicationRecord
  belongs_to :flash_sale, optional: true
  belongs_to :product_variant, optional: true
  after_create :update_product_variant_quantity
  before_destroy :roll_back_product_variant_quantity

  def update_product_variant_quantity
    product_variant.update(inventory_quantity: product_variant.inventory_quantity.to_i - sale_quantity.to_i)
  end

  def roll_back_product_variant_quantity
    product_variant.update(inventory_quantity: product_variant.inventory_quantity.to_i + sale_quantity.to_i)
  end
end
