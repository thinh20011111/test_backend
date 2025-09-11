class CreatePlaylists < ActiveRecord::Migration[6.1]
  def change
    create_table :playlists do |t|
      t.string :name, null: false
      t.string :code
      t.references :banner, column: :banner_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.text :description
      t.references :account, null: false, foreign_key: true
      t.references :page_owner, column: :page_owner_id, index: false, null: false, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.bigint :views_count, default: 0
      t.bigint :musics_count, default: 0
      t.references :music_category, foreign_key: true
      t.string :status
      t.timestamps
    end
  end
end
