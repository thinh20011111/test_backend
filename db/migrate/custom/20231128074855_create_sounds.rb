class CreateSounds < ActiveRecord::Migration[6.0]
  def change
    create_table :sounds do |t|
      t.string :name
      t.references :account, null: false, foreign_key: true
      t.references :media, column: :media_id, index: false, null: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }

      t.timestamps
    end
  end
end
