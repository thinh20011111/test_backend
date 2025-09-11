class CreatePageStatusAlerts < ActiveRecord::Migration[6.1]
  def change
    create_table :page_status_alerts do |t|
      t.references :page, null: false, foreign_key: true
      t.references :status, null: false, foreign_key: true
      t.string :keywords, null: false, array: true
      t.timestamps
    end
  end
end
