class AddIndexToUsersAccountId < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  def change
    add_index :users, :account_id, algorithm: :concurrently
  end
end
