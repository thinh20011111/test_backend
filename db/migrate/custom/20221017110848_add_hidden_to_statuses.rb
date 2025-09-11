class AddHiddenToStatuses < ActiveRecord::Migration[6.1]
  def up
    add_column :statuses, :hidden, :boolean
    Status.update(hidden: :false)
    change_column_default :statuses, :hidden, false
  end

  def down
    remove_column :statuses, :hidden
  end
end
