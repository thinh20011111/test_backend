class AddShareMusicToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :shared_music, column: :shared_music_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :musics, column: :shared_music_id, on_delete: :cascade, validate: false
  end
end
