class AddMentionStatusToMention < ActiveRecord::Migration[6.1]
  def change
    add_column :mentions, :mentions_status, :string
    change_column_default :mentions, :mentions_status, :pending
    Mention.update_all(:mentions_status => :pending)
  end
end
