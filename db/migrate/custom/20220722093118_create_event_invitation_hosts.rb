class CreateEventInvitationHosts < ActiveRecord::Migration[6.1]
  def change
    create_table :event_invitation_hosts do |t|
      t.references :event, foreign_key: {on_delete: :cascade }, null: false
      t.references :account,  foreign_key: {on_delete: :cascade }
      t.references :target_account, column: :target_account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :status
      t.timestamps
    end
  end
end
