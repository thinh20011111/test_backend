class AddPageToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :page, column: :page_id, index: {algorithm: :concurrently}, null: true
  end
end
