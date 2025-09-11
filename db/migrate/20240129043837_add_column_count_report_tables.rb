class AddColumnCountReportTables < ActiveRecord::Migration[6.1]
  def up
    add_column :groups, :status, :string
    add_column :statuses, :count_report, :integer
    add_column :accounts, :count_report, :integer
    add_column :groups, :count_report, :integer
    change_column_default :statuses, :count_report, 0
    change_column_default :accounts, :count_report, 0
    change_column_default :groups, :count_report, 0
    change_column_default :groups, :status, 'active'
    Status.update_all(count_report: 0)
    Account.update_all(count_report: 0)
    Group.update_all(count_report: 0, status: 'active')
  end
  def down
    remove_column :statuses, :count_report
    remove_column :accounts, :count_report
    remove_column :groups, :count_report
    remove_column :groups, :status

  end
end
