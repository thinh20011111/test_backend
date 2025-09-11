class CreateProductOptions < ActiveRecord::Migration[6.1]
  def change
    create_table :product_options do |t|
      t.references :product, foreign_key: true
      t.string :name, null: false
      t.string :position, null: false
      t.string :values, array: true, null: false, default: []
      t.timestamps
    end
  end
end
