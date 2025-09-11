class AddBannerToRecruit < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    safety_assured { remove_column :recruits, :banner_url }
    add_reference :recruits, :banner, column: :banner_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :recruits, :media_attachments, column: :banner_id, on_delete: :cascade, validate: false
  end

  def down
    add_column :recruits, :banner_url, :text
    safety_assured { remove_column :recruits, :banner_id }
  end
end
