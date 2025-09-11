class CreateGroupActivityLogs < ActiveRecord::Migration[6.1]
  def change
    create_table :group_activity_logs do |t|
      t.references :group, column: :group_id, index: false, null: false, foreign_key: { to_table: :groups, on_delete: :cascade }
      t.references :account, column: :account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :partner, column: :partner_id, index: false, null: true, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :entity_type, null: true
      t.bigint :entity_id, null: true
      t.string :activity_type, null: true
      t.text :description, null: true
      t.text :note, null: true
      t.jsonb :payload, null: true
      t.string :url, null: true
      t.timestamps
    end
  end
end
