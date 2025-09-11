class CreatePageCategoriesPages < ActiveRecord::Migration[6.1]
  def change
    create_table :page_categories_pages do |t|
      t.references :page, null: false, foreign_key: true
      t.references :page_category, null: false, foreign_key: true

      t.timestamps
    end
      safety_assured {remove_column :pages, :page_category_id}
  end
end
