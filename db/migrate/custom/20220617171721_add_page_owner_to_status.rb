class AddPageOwnerToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  
  def change
    add_reference :statuses, :page_owner, column: :page_owner_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :pages, column: :page_owner_id, on_delete: :cascade, validate: false
  end
end
