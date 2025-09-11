class CreateAccountFeaturedContents < ActiveRecord::Migration[6.1]
  def change
    create_table :account_featured_contents do |t|
      t.references :account, column: :account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :title, null: false
      t.integer :media_count
      t.timestamps
    end
  end
end
