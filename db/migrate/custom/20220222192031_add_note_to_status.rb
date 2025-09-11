class AddNoteToStatus < ActiveRecord::Migration[6.1]
  def change
    add_column :statuses, :note, :text
  end
end
