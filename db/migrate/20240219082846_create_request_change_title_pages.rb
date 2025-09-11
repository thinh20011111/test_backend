class CreateRequestChangeTitlePages < ActiveRecord::Migration[6.1]
  def change
    create_table :request_change_title_pages do |t|
      t.references :page, foreign_key: true
      t.string :new_title
      t.string :note_admin
      t.references :account, foreign_key: true
      t.references :account_approve, column: :account_approve_id, index: false, foreign_key: { to_table: :accounts, null: true, on_delete: :cascade }
      t.timestamps
    end
  end
end