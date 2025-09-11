class AddColToMusic < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_column :musics, :note, :text
    add_reference :musics, :from_account, column: :from_account_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :musics, :accounts, column: :from_account_id, on_delete: :cascade, validate: false
  end
end
