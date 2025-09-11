class AddFromAccountReferenceToCourses < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!

  def change
    add_reference :courses, :from_account, index: { algorithm: :concurrently }, null: true
    add_foreign_key :courses, :accounts, column: :from_account_id, on_delete: :cascade, validate: false
  end
end
