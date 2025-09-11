class CreateProductKeywords < ActiveRecord::Migration[6.1]
  def change
    create_table :product_keywords do |t|
      t.string :name, null: false
      t.references :product_category, foreign_key: true
      t.bigint :score, null: false, default: 1
      t.timestamps
    end
  end
end
