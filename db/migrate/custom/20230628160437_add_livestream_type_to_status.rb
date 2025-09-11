class AddLivestreamTypeToStatus < ActiveRecord::Migration[6.1]
  def change
    add_column :statuses, :livestream_type, :string
    add_column :status_stats, :viewers, :bigint
    change_column_default :status_stats, :viewers, 0
    StatusStat.update_all(:viewers => 0)
  end
end
