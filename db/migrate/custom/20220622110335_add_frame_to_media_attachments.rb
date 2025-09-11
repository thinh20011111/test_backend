class AddFrameToMediaAttachments < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :media_attachments, :frame, column: :frame_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :media_attachments, :frames, column: :frame_id, on_delete: :cascade, validate: false
    add_column :media_attachments, :show_url, :text
  end
end
