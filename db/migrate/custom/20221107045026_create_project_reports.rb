class CreateProjectReports < ActiveRecord::Migration[6.1]
  def change
    create_table :project_reports do |t|
      t.references :project, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.references :report_category, null: false, foreign_key: true
      t.text :note
      t.timestamps
    end
  end
end
