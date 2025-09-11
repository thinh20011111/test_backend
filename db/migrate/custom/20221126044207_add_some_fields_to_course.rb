class AddSomeFieldsToCourse < ActiveRecord::Migration[6.1]
  def up
    add_column :courses, :allow_discussion, :boolean
    change_column_default :courses, :allow_discussion, true
    add_column :courses, :age_restrictions, :integer
    change_column_default :courses, :age_restrictions, 0
  end

  def down
    remove_column :courses, :allow_discussion
    remove_column :courses, :age_restrictions
  end
end
