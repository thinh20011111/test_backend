class AddSalePriceToProductVariant < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_column :product_variants, :sale_price, :float
    add_column :product_variants, :sale_quantity, :integer
    add_reference :products, :flash_sale, column: :flash_sale_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :products, :flash_sales, column: :flash_sale_id, on_delete: :cascade, validate: false
  end
end
