class AddFollowerVisibilityToAccountSettings < ActiveRecord::Migration[6.1]
  def change
    add_column :account_settings, :follower_visibility, :int
    AccountSetting.update_all(:follower_visibility => :public)
    add_column :account_settings, :following_visibility, :int
    AccountSetting.update_all(:following_visibility => :public)
  end
end
