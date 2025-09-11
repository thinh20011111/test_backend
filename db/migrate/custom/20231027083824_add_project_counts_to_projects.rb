class AddProjectCountsToProjects < ActiveRecord::Migration[6.1]
  def up
    add_column :projects,:project_donates_count, :integer
    
    change_column_default :projects,:project_donates_count, 0

    Project.update_all(
      :project_donates_count =>0
    )
  end

  def down
    remove_column :projects ,:project_donates_count
  end
end
