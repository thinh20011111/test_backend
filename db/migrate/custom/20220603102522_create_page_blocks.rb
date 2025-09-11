class CreatePageBlocks < ActiveRecord::Migration[6.1]
  def change
    create_table :page_blocks do |t|
      t.references :page, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.references :target_account, column: :target_account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.timestamps
    end
  end
end
