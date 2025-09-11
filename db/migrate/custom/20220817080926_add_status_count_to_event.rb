class AddStatusCountToEvent < ActiveRecord::Migration[6.1]
  def up
    add_column :events, :statuses_count, :integer
    Event.unscoped.update_all(:statuses_count => 0)
    change_column_default :events, :statuses_count, 0
  end

  def down
    remove_column :events, :statuses_count
  end
end
