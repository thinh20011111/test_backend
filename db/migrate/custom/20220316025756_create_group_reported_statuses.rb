class CreateGroupReportedStatuses < ActiveRecord::Migration[6.1]
  def change
    create_table :group_reported_statuses do |t|
      t.belongs_to :account, foreign_key: { on_delete: :cascade }, null: false
      t.belongs_to :group, foreign_key: { on_delete: :cascade }, null: false
      t.belongs_to :status, foreign_key: { on_delete: :cascade }, null: false
      t.integer :category
      t.timestamps
    end
  end
end
