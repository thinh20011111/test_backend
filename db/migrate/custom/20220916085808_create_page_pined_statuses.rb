class CreatePagePinedStatuses < ActiveRecord::Migration[6.1]
  def change
    create_table :page_pined_statuses do |t|
      t.references :page, foreign_key: {on_delete: :cascade }, null: false
      t.references :status, foreign_key: {on_delete: :cascade }, null: false
      t.references :account, foreign_key: {on_delete: :cascade }, null: false
      t.timestamps
    end
    safety_assured { remove_column :pages, :pined_status_id }
  end
end
