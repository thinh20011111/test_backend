class AddFirstUpdateProfileToAccounts < ActiveRecord::Migration[6.1]
  def up
    add_column :accounts, :first_update_profile, :boolean
    change_column_default :accounts, :first_update_profile, false
    Account.update_all(:first_update_profile => true)
  end

  def down
    remove_column :accounts, :first_update_profile
  end
end
