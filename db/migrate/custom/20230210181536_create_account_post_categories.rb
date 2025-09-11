class CreateAccountPostCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :account_post_categories do |t|
      t.references :category, foreign_key: true
      t.references :post_category, foreign_key: true
      t.timestamps
    end
  end
end
