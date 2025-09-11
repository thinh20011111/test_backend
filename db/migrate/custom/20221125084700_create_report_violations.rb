class CreateReportViolations < ActiveRecord::Migration[6.1]
  def change
    create_table :report_violations do |t|
      t.bigint :entity_id
      t.string :entity_type
      t.references :report_category, null: false, foreign_key: true
      t.integer :report_violation_status, default: 0
      t.text :note
      t.timestamps
    end
  end
end
