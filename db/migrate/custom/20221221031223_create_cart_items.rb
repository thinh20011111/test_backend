class CreateCartItems < ActiveRecord::Migration[6.1]
  def change
    create_table :cart_items do |t|
      t.references :shopping_cart, foreign_key: true
      t.references :product_variant, foreign_key: true
      t.references :page, foreign_key: true
      t.integer :quantity
      t.timestamps
    end
  end
end
