class AddColumnForRecruitAndGroupStatusAlert < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    add_column :group_status_alerts, :deleted_at, :datetime
    add_column :recruits, :status, :string
    add_reference :recruits, :report_violation, index: { algorithm: :concurrently }, null: true
    add_foreign_key :recruits, :report_violations, column: :report_violation_id, on_delete: :cascade, validate: false
    change_column_default :recruits, :status, 'active'
    Recruit.update_all(status: 'active')
  end
  def down
    remove_column :group_status_alerts, :deleted_at
    remove_column :recruits, :status
    remove_column :recruits, :report_violation_id
  end
end
