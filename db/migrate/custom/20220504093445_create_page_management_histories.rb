class CreatePageManagementHistories < ActiveRecord::Migration[6.1]
  def change
    create_table :page_management_histories do |t|
      t.references :page, column: :page_id, index: false, null: false, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.references :account, column: :account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :target_account, column: :target_account_id, index: false, null: true, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :activity_type, null: true
      t.text :description, null: true
      t.jsonb :payload, null: true
      t.string :url, null: true
      t.timestamps
    end
  end
end
