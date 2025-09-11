class AddSomeColumnToAccountSettings < ActiveRecord::Migration[6.1]
  def change
    add_column :account_settings, :who_can_follow_me, :integer
    change_column_default :account_settings, :who_can_follow_me, 0
    AccountSetting.update_all(:who_can_follow_me => 0)

    add_column :account_settings, :public_post_comment, :integer
    change_column_default :account_settings, :public_post_comment, 0
    AccountSetting.update_all(:public_post_comment => 0)

    add_column :account_settings, :public_post_notification, :integer
    change_column_default :account_settings, :public_post_notification, 0
    AccountSetting.update_all(:public_post_notification => 0)

    add_column :account_settings, :public_profile_info, :integer
    change_column_default :account_settings, :public_profile_info, 0
    AccountSetting.update_all(:public_profile_info => 0)

    add_column :account_settings, :off_preview, :boolean
    change_column_default :account_settings, :off_preview, true
    AccountSetting.update_all(:off_preview => true)

    add_column :account_settings, :comment_ranking, :boolean
    change_column_default :account_settings, :comment_ranking, false
    AccountSetting.update_all(:comment_ranking => false)

  end
end
