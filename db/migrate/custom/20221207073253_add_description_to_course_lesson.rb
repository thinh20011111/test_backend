class AddDescriptionToCourseLesson < ActiveRecord::Migration[6.1]
  def change
    add_column :course_lessons, :description_lesson, :string
  end
end
