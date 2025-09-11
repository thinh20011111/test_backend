class AddBannerToMusic < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :musics, :banner, column: :banner_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :musics, :media_attachments, column: :banner_id, on_delete: :cascade, validate: false
  end
end
