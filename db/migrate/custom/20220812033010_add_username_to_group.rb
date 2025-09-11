class AddUsernameToGroup < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_column :groups, :username, :string
    add_index :groups, :username, unique: true, algorithm: :concurrently
  end
end
