class AddSomeFieldToCourse < ActiveRecord::Migration[6.1]
  def up
    add_column :courses, :rating_count, :integer
    change_column_default :courses, :rating_count, 0
    add_column :courses, :rating_sum, :integer
    change_column_default :courses, :rating_sum, 0
  end

  def down
    remove_column :courses, :rating_count
    remove_column :courses, :rating_sum
  end
end
