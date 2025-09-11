class AddModeratorToCourse < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :courses, :moderator, column: :moderator_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :courses, :accounts, column: :moderator_id, on_delete: :cascade, validate: false
  end
end
