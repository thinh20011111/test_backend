class AddActivityEmojiToStatuses < ActiveRecord::Migration[6.1]
  def change
    add_reference :statuses, :status_activity, index: false
  end
end
