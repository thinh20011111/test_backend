class AddPageCountsToPages < ActiveRecord::Migration[6.1]
  def up
    add_column :pages, :page_status_alerts_count, :integer
    
    change_column_default :pages, :page_status_alerts_count, 0

    Page.update_all(
      :page_status_alerts_count => 0,
    )
  end

  def down
    remove_column :pages, :page_status_alerts_count
  end
end
