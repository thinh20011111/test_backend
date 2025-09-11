class AddBackdatedTimeToStatus < ActiveRecord::Migration[7.0]
  def change
    add_column :statuses, :backdated_time, :datetime
  end
end
