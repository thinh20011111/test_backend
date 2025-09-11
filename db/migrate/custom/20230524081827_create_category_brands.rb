class CreateCategoryBrands < ActiveRecord::Migration[6.1]
  def change
    create_table :category_brands do |t|
      t.references :product_category, null: false, foreign_key: true
      t.references :brand, null: false, foreign_key: true
      t.timestamps
    end
  end
end
