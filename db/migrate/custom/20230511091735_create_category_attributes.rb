class CreateCategoryAttributes < ActiveRecord::Migration[6.1]
  def change
    create_table :category_attributes do |t|
      t.references :product_category, null: false, foreign_key: true
      t.references :product_attribute, null: false, foreign_key: true
      t.float :position, null: false
      t.timestamps
    end
  end
end
