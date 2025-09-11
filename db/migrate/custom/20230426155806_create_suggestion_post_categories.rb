class CreateSuggestionPostCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :suggestion_post_categories do |t|
      t.references :account, null: false, foreign_key: true
      t.references :post_category, null: false, foreign_key: true
      t.integer :views_count, null: false, default: 1
      t.string :source_type
      t.timestamps
    end
    add_index :suggestion_post_categories, [:account_id, :post_category_id], unique: true, name: 'index_suggestion_categories_on_account_id_and_post_category_id'
  end
end
