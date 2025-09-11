class AddUnreadToNotification < ActiveRecord::Migration[6.1]
  def up
    add_column :notifications, :read, :boolean
    Notification.unscoped.update_all(:read => true)
    change_column_default :notifications, :read, false
  end

  def down
    remove_column :notifications, :read
  end
end
