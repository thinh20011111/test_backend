class CreateProductImageAttachments < ActiveRecord::Migration[6.1]
  def change
    create_table :product_image_attachments do |t|
      t.references :product, foreign_key: true
      t.references :attachment, column: :attachment_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.timestamps
    end
  end
end
