class AddBackdatedTimeToStatuses < ActiveRecord::Migration[6.1]
  def up
    add_column :statuses, :backdated_time, :datetime
    Status.update_all("backdated_time = created_at")

  end

  def down
    remove_column :statuses, :backdated_time
  end
end
