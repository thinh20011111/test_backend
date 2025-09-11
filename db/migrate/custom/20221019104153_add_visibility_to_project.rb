class AddVisibilityToProject < ActiveRecord::Migration[6.1]
  def up
    add_column :projects, :visibility, :integer
    change_column_default :projects, :visibility, 0
    Project.update_all(visibility: 0)
  end

  def down
    remove_column :projects, :visibility
  end
end
