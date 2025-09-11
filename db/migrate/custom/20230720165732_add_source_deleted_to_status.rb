class AddSourceDeletedToStatus < ActiveRecord::Migration[6.1]
  def up
    add_column :statuses, :source_deleted, :boolean
    change_column_default :statuses, :source_deleted, false
    Status.update_all(:source_deleted => false)
  end

  def down
    remove_column :statuses, :source_deleted
  end
end
