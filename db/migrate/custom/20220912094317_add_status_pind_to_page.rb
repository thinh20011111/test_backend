class AddStatusPindToPage < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :pages, :pined_status, column: :pined_status_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :pages, :statuses, column: :pined_status_id, on_delete: :cascade, validate: false
  end
end
