class AddColumnIdReportViolationInPage < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    add_reference :pages, :report_violation, index: { algorithm: :concurrently }, null: true
    add_foreign_key :pages, :report_violations, column: :report_violation_id, on_delete: :cascade, validate: false
  end
  def down
    remove_column :pages, :report_violation_id
  end
end
