class CreatePageSettingNotifications < ActiveRecord::Migration[6.1]
  def change
    create_table :page_setting_notifications do |t|
      t.references :page, column: :page_id, index: false, null: false, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.boolean :global_notifications, default: true
      t.boolean :allow_notifications, default: true
      t.boolean :allow_sms_notifications, default: true
      t.boolean :allow_email_notifications, default: true
      t.boolean :new_message, default: true
      t.boolean :new_page_checkin, default: true
      t.boolean :new_page_mention, default: true
      t.boolean :new_page_review, default: true
      t.boolean :new_post_comment, default: true
      t.boolean :new_like, default: true
      t.boolean :new_like_on_page_post, default: true
      t.boolean :new_subscribers_to_event, default: true
      t.boolean :new_followers_of_page, default: true
      t.timestamps
    end
  end
end
