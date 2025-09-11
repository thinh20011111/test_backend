class AddPageToNotification < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  def change
    add_reference :notifications, :page_owner, index: {algorithm: :concurrently}, null: true
    add_foreign_key :notifications, :pages, column: :page_owner_id, on_delete: :cascade, validate: false
  end
end
