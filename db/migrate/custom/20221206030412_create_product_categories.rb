class CreateProductCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :product_categories do |t|
      t.string      :text
      t.references  :parent_category, foreign_key: { to_table: :product_categories }
      t.timestamps
    end
  end
end
