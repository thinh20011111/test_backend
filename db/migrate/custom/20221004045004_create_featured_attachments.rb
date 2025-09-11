class CreateFeaturedAttachments < ActiveRecord::Migration[6.1]
  def change
    create_table :featured_attachments do |t|
      t.references :account_featured_content, foreign_key: {on_delete: :cascade }, null: false
      t.references :media_attachment, foreign_key: {on_delete: :cascade }, null: false
      t.timestamps
    end
  end
end
