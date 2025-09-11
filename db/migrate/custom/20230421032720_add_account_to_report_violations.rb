class AddAccountToReportViolations < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :report_violations, :account, column: :account_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :report_violations, :accounts, column: :account_id, on_delete: :cascade, validate: false
  end
end
