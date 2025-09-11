class AddStatusToEvent < ActiveRecord::Migration[6.1]
  def up
    add_column :events, :status, :string
    change_column_default :events, :status, 'active'
    Event.update_all(status: 'active')
  end

  def down
    remove_column :events, :status
  end
end
