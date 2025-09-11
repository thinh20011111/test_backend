class CreateProductAttributes < ActiveRecord::Migration[6.1]
  def change
    create_table :product_attributes do |t|
      t.string :name, null: false
      t.string :code, null: false
      t.string :data_type, null: false
      t.timestamps
    end
  end
end
