class CreateHistoryStickers < ActiveRecord::Migration[6.1]
  def change
    create_table :history_stickers do |t|
      t.references :account, column: :account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.text :link, null: false
      t.timestamps
    end
  end
end
