class AddCommentersCountToStatusStats < ActiveRecord::Migration[7.0]
  def up
    add_column :status_stats, :commenters_count, :bigint
    change_column_default :status_stats, :commenters_count, 0

    StatusStat.update_all(
      :commenters_count => 0,
    )

    add_column :status_stats, :reblogers_count, :bigint
    change_column_default :status_stats, :reblogers_count, 0

    StatusStat.update_all(
      :reblogers_count => 0,
    )
  end

  def down
    remove_column :status_stats, :commenters_count
    remove_column :status_stats, :reblogers_count
  end
end
