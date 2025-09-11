class AddSomeFieldToEvent < ActiveRecord::Migration[6.1]
  def up
    add_column :events, :shared_event_to_group_count, :integer
    change_column_default :events, :shared_event_to_group_count, 0
    Event.update_all(:shared_event_to_group_count => 0)
  end

  def down
    remove_column :events, :shared_event_to_group_count
  end
end
