class AddTargetAccountToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :target_account, column: :target_account_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :accounts, column: :target_account_id, on_delete: :cascade, validate: false
  end
end
