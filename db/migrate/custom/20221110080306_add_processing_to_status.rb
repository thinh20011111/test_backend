class AddProcessingToStatus < ActiveRecord::Migration[6.1]
  def up
    add_column :statuses, :processing, :int
    change_column_default :statuses, :processing, 0
    Status.unscoped.update_all(:processing => 0)
  end

  def down
    remove_column :statuses, :processing
  end
end
