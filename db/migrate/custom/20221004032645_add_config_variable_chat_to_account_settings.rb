class AddConfigVariableChatToAccountSettings < ActiveRecord::Migration[6.1]

  def up
    add_column :account_settings, :allow_call_sound, :boolean
    AccountSetting.update_all(:allow_call_sound => true)
    change_column_default :account_settings, :allow_call_sound, true

    add_column :account_settings, :allow_chat_sound, :boolean
    AccountSetting.update_all(:allow_chat_sound => true)
    change_column_default :account_settings, :allow_chat_sound, true

    add_column :account_settings, :auto_open_chatbox, :boolean
    AccountSetting.update_all(:auto_open_chatbox => true)
    change_column_default :account_settings, :auto_open_chatbox, true

  end

  def down
    remove_column :account_settings, :allow_call_sound
    remove_column :account_settings, :allow_chat_sound
    remove_column :account_settings, :auto_open_chatbox
  end

end