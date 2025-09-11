class AddSoundIdToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :sound, column: :sound_id, index: {algorithm: :concurrently}, null: true
  end
end
