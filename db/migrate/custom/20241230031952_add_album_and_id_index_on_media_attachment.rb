class AddAlbumAndIdIndexOnMediaAttachment < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  def change
    remove_index :media_attachments, name: "index_media_attachments_on_album_id"

    add_index :media_attachments, [:album_id, :id], order: { id: :desc }, name: "index_media_attachments_on_album_id_and_id_desc", algorithm: :concurrently
  end
end
