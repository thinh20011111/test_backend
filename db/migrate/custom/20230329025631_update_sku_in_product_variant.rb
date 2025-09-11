class UpdateSkuInProductVariant < ActiveRecord::Migration[6.1]
  def change
    change_column_null :product_variants, :sku, true
  end
end
