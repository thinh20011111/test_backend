class AddSomeFieldToFlashSale < ActiveRecord::Migration[6.1]
  def up
    add_column :sale_product_variants, :active, :boolean
    change_column_default :sale_product_variants, :active, false
    SaleProductVariant.update_all(:active => true)
  end

  def down
    remove_column :sale_product_variants, :active
  end
end
