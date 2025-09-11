class CreateCampaigns < ActiveRecord::Migration[6.1]
  def change
    create_table :campaigns do |t|
      t.references :account, foreign_key: true
      t.string :title, null: false
      t.datetime :start_date, null: false
      t.datetime :due_date, null: false
      t.string :description
      t.references :banner, column: :banner_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.timestamps
    end
  end
end
