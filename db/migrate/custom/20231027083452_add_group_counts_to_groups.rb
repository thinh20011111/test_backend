class AddGroupCountsToGroups < ActiveRecord::Migration[6.1]
  def up
    add_column :groups, :group_status_alerts_count, :integer
    add_column :groups, :group_reported_statuses_count, :integer
    add_column :groups, :approved_group_statuses_count, :integer
    add_column :groups, :group_pending_statuses_count, :integer
    
    change_column_default :groups, :group_status_alerts_count, 0
    change_column_default :groups, :group_reported_statuses_count, 0
    change_column_default :groups, :approved_group_statuses_count, 0
    change_column_default :groups, :group_pending_statuses_count, 0

    Group.update_all(
      :group_status_alerts_count => 0,
      :group_reported_statuses_count => 0,
      :approved_group_statuses_count => 0,
      :group_pending_statuses_count => 0,
    )
  end

  def down
    remove_column :groups, :group_status_alerts_count
    remove_column :groups, :group_reported_statuses_count
    remove_column :groups, :approved_group_statuses_count
    remove_column :groups, :group_pending_statuses_count
  end
end
