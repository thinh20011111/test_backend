class AddIndexBackedTimeToStatus < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  def change
    add_column :statuses, :backdated_timestamp, :bigint
    safety_assured { remove_column :statuses, :backdated_time }
  end
end
