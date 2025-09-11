class AddShareAccountIdToStatus < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :share_status_account, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :accounts, column: :share_status_account_id, on_delete: :cascade, validate: false
    add_reference :statuses, :share_status_page, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :pages, column: :share_status_page_id, on_delete: :cascade, validate: false
  end
end
