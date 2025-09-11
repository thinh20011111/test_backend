class AddSoundToMediaAttachment < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    add_reference :media_attachments, :sound, column: :sound_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :media_attachments, :sounds, column: :sound_id, on_delete: :cascade, validate: false
    safety_assured {remove_column :statuses, :sound_id}
  end
  def down
    add_reference :statuses, :sound, column: :sound_id, index: {algorithm: :concurrently}, null: true
    safety_assured {remove_column :media_attachments, :sound_id}
  end
end
