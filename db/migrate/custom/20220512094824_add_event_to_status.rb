class AddEventToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :event, column: :event_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :events, column: :event_id, on_delete: :cascade, validate: false
  end
end
