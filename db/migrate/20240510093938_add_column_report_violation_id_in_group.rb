class AddColumnReportViolationIdInGroup < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  def up
    add_reference :groups, :report_violation, index: { algorithm: :concurrently }, null: true
    add_foreign_key :groups, :report_violations, column: :report_violation_id, on_delete: :cascade, validate: false
  end
  def down
    remove_column :groups, :report_violation_id
  end
end
