class AddModeratorToProject < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :projects, :moderator, column: :moderator_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :projects, :accounts, column: :moderator_id, on_delete: :cascade, validate: false
  end
end
