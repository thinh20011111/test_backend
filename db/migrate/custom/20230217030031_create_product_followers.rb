class CreateProductFollowers < ActiveRecord::Migration[6.1]
  def change
    create_table :product_followers do |t|
      t.references :product, foreign_key: true
      t.references :account, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
  end
end
