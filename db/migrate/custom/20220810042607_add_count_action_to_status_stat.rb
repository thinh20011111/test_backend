class AddCountActionToStatusStat < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    add_column :status_stats, :impressions, :bigint
    change_column_default :status_stats, :impressions, 0
    add_column :status_stats, :people_reached, :bigint
    change_column_default :status_stats, :people_reached, 0
    add_column :status_stats, :engagement, :bigint
    change_column_default :status_stats, :engagement, 0
    add_column :status_stats, :link_clicks, :bigint
    change_column_default :status_stats, :link_clicks, 0
    add_column :status_stats, :view_3s, :bigint
    change_column_default :status_stats, :view_3s, 0
    add_column :status_stats, :view_60s, :bigint
    change_column_default :status_stats, :view_60s, 0
    StatusStat.unscoped.in_batches do |relation| 
      relation.update_all impressions: 0, people_reached: 0, engagement: 0, link_clicks: 0, view_3s: 0, view_60s: 0
      sleep(0.01)
    end
  end
  
  def down
    remove_column :status_stats, :impressions
    remove_column :status_stats, :people_reached
    remove_column :status_stats, :engagement
    remove_column :status_stats, :link_clicks
    remove_column :status_stats, :view_3s
    remove_column :status_stats, :view_60s
  end
end
