class AddPageOwnerIdToEvent < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :events, :page_owner, column: :page_owner_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :events, :pages, column: :page_owner_id, on_delete: :cascade, validate: false
  end
end
