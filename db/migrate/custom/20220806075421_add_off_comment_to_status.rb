class AddOffCommentToStatus < ActiveRecord::Migration[6.1]
  def up
    add_column :statuses, :off_comment, :boolean
    Status.unscoped.update_all(:off_comment => false)
    change_column_default :statuses, :off_comment, false
  end

  def down
    remove_column :statuses, :off_comment
  end
end
