class CreateGroupInvitations < ActiveRecord::Migration[6.1]
  def change
    create_table :group_invitations do |t|
      t.references :account, column: :account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :target_account, column: :target_account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :group, column: :group_id, index: false, null: false, foreign_key: { to_table: :groups, on_delete: :cascade }
      t.string :role 
      t.timestamps
    end
  end
end
