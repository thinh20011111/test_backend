class CreateSaleProductVariants < ActiveRecord::Migration[6.1]
  def change
    create_table :sale_product_variants do |t|
      t.references :flash_sale, null: false, foreign_key: true
      t.references :product_variant, null: false, foreign_key: true
      t.float :sale_price
      t.integer :sale_quantity
      t.timestamps
    end
  end
end
