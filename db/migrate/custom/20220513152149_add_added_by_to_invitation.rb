class AddAddedByToInvitation < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :event_accounts, :added_by, column: :added_by_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :event_accounts, :accounts, column: :added_by_id, on_delete: :cascade, validate: false

    add_reference :page_accounts, :added_by, column: :added_by_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :page_accounts, :accounts, column: :added_by_id, on_delete: :cascade, validate: false

    add_reference :group_accounts, :added_by, column: :added_by_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :group_accounts, :accounts, column: :added_by_id, on_delete: :cascade, validate: false

  end
end
