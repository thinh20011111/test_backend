class AddStatusToReports < ActiveRecord::Migration[6.1]
  def change
    add_column :reports, :report_status, :int
    Report.unscoped.update_all(:report_status => 0)
  end
end
