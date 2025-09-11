class CreateCourseChapters < ActiveRecord::Migration[6.1]
  def change
    create_table :course_chapters do |t|
      t.references :course, foreign_key: true
      t.string :title, null: false
      t.float :ordinal_number
      t.integer :lesson_count, default: 0
      t.timestamps
    end
  end
end
