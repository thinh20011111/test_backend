class CreatePageFeedbacks < ActiveRecord::Migration[6.1]
  def change
    create_table :page_feedbacks do |t|
      t.references :account, column: :account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :page, column: :page_id, index: false, null: false, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.text :content 
      t.float :rating 
      t.timestamps
    end
  end
end
