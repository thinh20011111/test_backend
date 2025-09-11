class CreateSonglists < ActiveRecord::Migration[6.1]
  def change
    create_table :songlists do |t|
      t.string :name, null: false
      t.references :account, null: false, foreign_key: true
      t.references :banner, column: :banner_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.timestamps
    end
  end
end
