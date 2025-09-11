class CreateAllowNotificationPosts < ActiveRecord::Migration[6.1]
  def change
    create_table :allow_notification_posts do |t|
      t.string :status_id
      t.string :account_id
      t.timestamps
    end
  end
end
