class AddColumnNoteAdminReportViolations < ActiveRecord::Migration[6.1]
  def change
    add_column :report_violations, :note_admin, :string
    ReportViolation.where(report_violation_status: :approved).update_all(note_admin: 'Dự án của bạn chứa nội dung không hợp lệ')
  end
end
