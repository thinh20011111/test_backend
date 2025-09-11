class CreateMusics < ActiveRecord::Migration[6.1]
  def change
    create_table :musics do |t|
      t.string :name, null: false
      t.text :lyrics
      t.references :media, column: :media_id, index: false, null: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.references :music_category, foreign_key: true
      t.references :status, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.references :page_owner, column: :page_owner_id, index: false, null: false, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.bigint :views_count, default: 0
      t.string :status
      t.timestamps
    end
  end
end
