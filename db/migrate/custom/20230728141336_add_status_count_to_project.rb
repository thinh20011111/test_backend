class AddStatusCountToProject < ActiveRecord::Migration[6.1]
  def up
    add_column :projects, :statuses_count, :bigint
    add_column :projects, :shares_count, :bigint
    add_column :events, :shares_count, :bigint

    change_column_default :projects, :statuses_count, 0
    Project.update_all(:statuses_count => false)

    change_column_default :projects, :shares_count, 0
    Project.update_all(:shares_count => false)

    change_column_default :events, :shares_count, 0
    Event.update_all(:shares_count => false)
  end

  def down
    remove_column :projects, :statuses_count
    remove_column :projects, :shares_count
    remove_column :projects, :shares_count
  end
end
