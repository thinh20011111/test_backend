class CreateProductAttributeValues < ActiveRecord::Migration[6.1]
  def change
    create_table :product_attribute_values do |t|
      t.references :account, foreign_key: true
      t.references :product_attribute, foreign_key: true
      t.text :value, null: false
      t.boolean :is_default, null: false, default: true
      t.timestamps
    end
  end
end


