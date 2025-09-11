class AddRepliesTotalToStatus < ActiveRecord::Migration[6.1]
  def up
    add_column :status_stats, :replies_total, :bigint
    StatusStat.unscoped.update_all( "replies_total=replies_count")
    change_column_default :status_stats, :replies_total, 0
  end

  def down
    remove_column :status_stats, :replies_total, :bigint
  end

end
