class CreateReportViolationAttachments < ActiveRecord::Migration[6.1]
  def change
    create_table :report_violation_attachments do |t|
      t.references :report_violation, foreign_key: true
      t.references :media_attachment, foreign_key: true
      t.timestamps
    end
  end
end
