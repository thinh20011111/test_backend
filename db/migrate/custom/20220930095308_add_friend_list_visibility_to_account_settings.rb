class AddFriendListVisibilityToAccountSettings < ActiveRecord::Migration[6.1]
  def up
    add_column :account_settings, :friend_list_visibility, :integer
    AccountSetting.update_all(:friend_list_visibility => :public)
    change_column_default :account_settings, :friend_list_visibility, :public
  end
  
  def down
    remove_column :account_settings, :friend_list_visibility
  end
end
