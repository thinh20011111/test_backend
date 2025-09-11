class AddSharePageToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :shared_page, column: :shared_page_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :pages, column: :shared_page_id, on_delete: :cascade, validate: false
    add_reference :statuses, :shared_group, column: :shared_group_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :groups, column: :shared_group_id, on_delete: :cascade, validate: false
    add_reference :statuses, :shared_event, column: :shared_event_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :events, column: :shared_event_id, on_delete: :cascade, validate: false
  end
end
