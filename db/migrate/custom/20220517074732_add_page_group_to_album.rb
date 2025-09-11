class AddPageGroupToAlbum < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :albums, :page, column: :page_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :albums, :pages, column: :page_id, on_delete: :cascade, validate: false
    add_reference :albums, :group, column: :group_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :albums, :groups, column: :group_id, on_delete: :cascade, validate: false
  end
end
