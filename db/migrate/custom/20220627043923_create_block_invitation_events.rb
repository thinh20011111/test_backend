class CreateBlockInvitationEvents < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    create_table :block_invitation_events do |t|
      t.references :target_account, column: :target_account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :account, null: false, foreign_key: true
      t.timestamps
    end
    add_index :block_invitation_events, [:account_id, :target_account_id], unique: true, algorithm: :concurrently,  name: 'unique_block_event'
  end
end
