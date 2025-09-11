class AddUsernameToPages < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_column :pages, :username, :string
    add_index :pages, :username, unique: true, algorithm: :concurrently
  end
end
