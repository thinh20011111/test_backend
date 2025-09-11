class RemoveDateInCourse < ActiveRecord::Migration[6.1]
  def up
    safety_assured {remove_column :courses, :start_date}
    safety_assured {remove_column :courses, :due_date}
  end

  def down
    add_column :courses, :start_date, :datetime
    add_column :courses, :due_date, :datetime
  end
end
