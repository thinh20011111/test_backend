class CreateProductVariants < ActiveRecord::Migration[6.1]
  def change
    create_table :product_variants do |t|
      t.references :product, foreign_key: true
      t.string :title, null: false
      t.float :price, null: false
      t.float :compare_at_price
      t.string :sku, null: false
      t.integer :position, null: false
      t.string :option1
      t.string :option2
      t.float :weight
      t.string :weight_unit
      t.integer :inventory_quantity, null: false
      t.integer :old_inventory_quantity, null: false
      t.references :image, column: :image_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.boolean :requires_shipping
      t.timestamps
    end
  end
end
