class CreatePostCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :post_categories do |t|
      t.string :name, null: false
      t.references  :parent, foreign_key: { to_table: :post_categories }
      t.timestamps
    end
  end
end
