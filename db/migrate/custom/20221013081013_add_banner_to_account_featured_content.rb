class AddBannerToAccountFeaturedContent < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :account_featured_contents, :banner, column: :banner_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :account_featured_contents, :media_attachments, column: :banner_id, on_delete: :cascade, validate: false
  end
end
