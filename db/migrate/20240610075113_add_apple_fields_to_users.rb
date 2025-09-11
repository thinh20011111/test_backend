class AddAppleFieldsToUsers < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :email_verified, :boolean
    add_column :users, :is_private_email, :boolean
  end
end
