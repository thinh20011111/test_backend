class UpdateEventStatus < ActiveRecord::Migration[7.0]
  def up
    change_column_default :events, :status, 'active'
    Event.where(status: nil).update_all(status: 'active')
  end

  def down
  end
end
