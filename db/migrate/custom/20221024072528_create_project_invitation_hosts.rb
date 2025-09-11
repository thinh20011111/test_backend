class CreateProjectInvitationHosts < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    create_table :project_invitation_hosts do |t|
      t.references :project, foreign_key: {on_delete: :cascade }, null: false
      t.references :account,  foreign_key: {on_delete: :cascade }
      t.references :target_account, column: :target_account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :status
      t.timestamps
    end
    add_reference :project_invitation_hosts, :page_owner, column: :page_owner_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :project_invitation_hosts, :pages, column: :page_owner_id, on_delete: :cascade, validate: false
  end
end
