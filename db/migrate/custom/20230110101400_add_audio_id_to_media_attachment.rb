class AddAudioIdToMediaAttachment < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :media_attachments, :audio, column: :audio_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :media_attachments, :media_attachments, column: :audio_id, on_delete: :nullify, validate: false
  end
end
