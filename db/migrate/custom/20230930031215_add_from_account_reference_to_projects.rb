class AddFromAccountReferenceToProjects < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!

  def change
    add_reference :projects, :from_account, index: { algorithm: :concurrently }, null: true
    add_foreign_key :projects, :accounts, column: :from_account_id, on_delete: :cascade, validate: false
  end
end
