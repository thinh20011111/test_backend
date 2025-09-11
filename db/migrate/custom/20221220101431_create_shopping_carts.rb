class CreateShoppingCarts < ActiveRecord::Migration[6.1]
  def change
    create_table :shopping_carts do |t|
      t.references :account, foreign_key: true
      t.integer :product_count, default: 0
      t.integer :total_count, default: 0
      t.float :subtotal, default: 0.0
      t.timestamps
    end
  end
end
