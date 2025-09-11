class AddIndexToAllowNotifiationPost < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  def change
    add_index :allow_notification_posts, [:status_id, :account_id], name: "index_allow_notification_posts_on_status_id_and_account_id", algorithm: :concurrently
  end
end
