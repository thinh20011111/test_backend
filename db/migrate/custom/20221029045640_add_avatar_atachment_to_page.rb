class AddAvatarAtachmentToPage < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :pages, :avatar_attachment, column: :avatar_attachment_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :pages, :media_attachments, column: :avatar_attachment_id, on_delete: :cascade, validate: false
  end
end
