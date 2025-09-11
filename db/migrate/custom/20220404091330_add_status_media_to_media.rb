class AddStatusMediaToMedia < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :media_attachments, :status_media, column: :status_media_id, index: {algorithm: :concurrently}, null: true
  end
end
