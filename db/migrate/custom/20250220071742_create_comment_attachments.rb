class CreateCommentAttachments < ActiveRecord::Migration[7.0]
  def change
    create_table :comment_attachments do |t|
      t.belongs_to :comment, foreign_key: { on_delete: :cascade }
      t.attachment :file
      t.string :remote_url
      t.belongs_to :account, foreign_key: { on_delete: :cascade }, null: false
      t.integer :type, default: 0, nullable: false
      t.json :file_meta
      t.text :description
      t.string :blurhash
      t.integer :processing
      t.timestamps
      t.integer :file_storage_schema_version
      t.attachment :thumbnail
      t.string :thumbnail_remote_url
      t.string :shortcode
      t.string :video_id     
      t.boolean :attachment_linked       
      t.string :low_quality_video       
    end
  end
end
