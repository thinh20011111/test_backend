class AddPageOwnerIdToEventHost < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :event_invitation_hosts, :page_owner, column: :page_owner_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :event_invitation_hosts, :pages, column: :page_owner_id, on_delete: :cascade, validate: false

    add_reference :event_hosts, :page_owner, column: :page_owner_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :event_hosts, :pages, column: :page_owner_id, on_delete: :cascade, validate: false

  end
end
