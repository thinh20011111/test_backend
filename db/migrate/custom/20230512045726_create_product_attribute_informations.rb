class CreateProductAttributeInformations < ActiveRecord::Migration[6.1]
  def change
    create_table :product_attribute_informations do |t|
      t.references :product, null: false, foreign_key: true
      t.references :product_attribute, null: false, foreign_key: true
      t.string :name, null: false
      t.string :value, array: true, default: []
      t.timestamps
    end
  end
end
