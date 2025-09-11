class AddApprovalTimeToProject < ActiveRecord::Migration[6.1]
  def up
    add_column :projects, :approval_time, :datetime
    Project.find_in_batches do |projects|
      projects.each do |project|
        project.update(approval_time: project.updated_at)
      end
    end
  end

  def down
    safety_assured {remove_column :projects, :approval_time}
  end
end
