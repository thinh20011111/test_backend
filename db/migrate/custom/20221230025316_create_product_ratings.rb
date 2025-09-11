class CreateProductRatings < ActiveRecord::Migration[6.1]
  def change
    create_table :product_ratings do |t|
      t.references :account, foreign_key: true
      t.references :product, foreign_key: true
      t.references :order, foreign_key: true
      t.references :product_variant, foreign_key: true
      t.references :comment, index: false, null: true, foreign_key: { to_table: :statuses, on_delete: :cascade }
      t.integer :rating_point
      t.timestamps
    end
  end
end
