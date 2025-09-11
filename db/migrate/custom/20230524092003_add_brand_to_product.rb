class AddBrandToProduct < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    safety_assured { remove_column :products, :brand }
    add_reference :products, :brand, column: :brand_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :products, :brands, column: :brand_id, on_delete: :cascade, validate: false
    add_index :product_attributes, :code, unique: true, algorithm: :concurrently
  end
end
