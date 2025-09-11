class AddAlbumIdToMediaAttachment < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :media_attachments, :album, column: :album_id, index: {algorithm: :concurrently}, null: true
    add_reference :statuses, :album, column: :album_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :albums, column: :album_id, on_delete: :cascade, validate: false
    add_foreign_key :media_attachments, :albums, column: :album_id, on_delete: :cascade, validate: false
  end
end
