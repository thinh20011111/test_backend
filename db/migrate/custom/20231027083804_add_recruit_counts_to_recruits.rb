class AddRecruitCountsToRecruits < ActiveRecord::Migration[6.1]
  def up
    add_column :recruits,:recruit_applys_count, :integer
    
    change_column_default :recruits,:recruit_applys_count, 0

    Recruit.update_all(
      :recruit_applys_count => 0,
    )
  end
  def down
    remove_column :recruits,:recruit_applys_count
  end
end
