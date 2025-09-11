class AddSomeFieldToAllowNotificatioPost < ActiveRecord::Migration[6.1]
  def up
    add_column :allow_notification_posts, :allow, :boolean
    change_column_default :allow_notification_posts, :allow, true
    AllowNotificationPost.update_all(:allow => true)
    add_column :allow_notification_posts, :status_id, :bigint
    add_column :allow_notification_posts, :account_id, :bigint
  end

  def down
    remove_column :allow_notification_posts, :allow
    remove_column :allow_notification_posts, :status_id
    remove_column :allow_notification_posts, :account_id
  end
end
