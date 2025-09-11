class AddPageIdToProject < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :projects, :page, column: :page_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :projects, :pages, column: :page_id, on_delete: :cascade, validate: false
  end
end
