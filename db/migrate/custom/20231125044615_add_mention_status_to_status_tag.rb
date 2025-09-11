class AddMentionStatusToStatusTag < ActiveRecord::Migration[6.1]
  def change
    add_column :status_tags, :mentions_status, :string
    change_column_default :status_tags, :mentions_status, 'pending'
    StatusTag.where(silent: true).update_all(mentions_status: 'rejected')
    StatusTag.where(silent: false).update_all(mentions_status: 'approved')
  end
end
