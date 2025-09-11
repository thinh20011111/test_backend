class AddEntityToMediaAttachment < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  def change
    add_column :media_attachments, :owner_type, :string
    add_column :media_attachments, :owner_id, :bigint
    add_column :media_attachments, :post_type, :integer
    add_column :media_attachments, :visibility, :integer

    add_reference :media_attachments, :post_category, index: {algorithm: :concurrently}, null: true

    add_index :media_attachments, [:owner_type, :owner_id], algorithm: :concurrently
    add_index :media_attachments, :post_type, algorithm: :concurrently
    add_index :media_attachments, :visibility, algorithm: :concurrently

  end
end
