class AddUniquePhoneNumberToUser < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!

  def change
    add_index :users, :phone_number, unique: true, algorithm: :concurrently
  end
end
