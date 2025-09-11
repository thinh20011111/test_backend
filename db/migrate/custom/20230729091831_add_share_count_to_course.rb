class AddShareCountToCourse < ActiveRecord::Migration[6.1]
  def up
    add_column :courses, :shares_count, :bigint
    change_column_default :courses, :shares_count, 0
    Course.update_all(:shares_count => false)
  end

  def down
    remove_column :courses, :shares_count
  end
end
