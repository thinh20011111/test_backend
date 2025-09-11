class AddVideoCountsToCourses < ActiveRecord::Migration[6.1]
  def change
    add_column :courses, :video_counts, :integer
    change_column_default :courses, :video_counts, 0
    Course.update_all(:video_counts => 0)
  end

  def down
    remove_column :courses, :video_counts
  end
end
