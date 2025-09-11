class AddPitchdeckToProject < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :projects, :pitchdeck, column: :pitchdeck_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :projects, :media_attachments, column: :pitchdeck_id, on_delete: :cascade, validate: false
  end
end
