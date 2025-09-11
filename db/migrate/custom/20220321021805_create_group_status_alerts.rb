class CreateGroupStatusAlerts < ActiveRecord::Migration[6.1]
  def change
    create_table :group_status_alerts do |t|
      t.belongs_to :status, foreign_key: { on_delete: :cascade,to_table: :statuses }, null: false
      t.belongs_to :group, foreign_key: { on_delete: :cascade,to_table: :groups }, null: false
      t.string :keywords, null: false, array: true
      t.timestamps
    end
  end
end
