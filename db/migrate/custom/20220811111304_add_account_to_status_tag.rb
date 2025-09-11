class AddAccountToStatusTag < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :status_tags, :account, column: :account_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :status_tags, :accounts, column: :account_id, on_delete: :cascade, validate: false
  end
end
