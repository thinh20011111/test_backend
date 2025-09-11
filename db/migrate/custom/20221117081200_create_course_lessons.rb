class CreateCourseLessons < ActiveRecord::Migration[6.1]
  def change
    create_table :course_lessons do |t|
      t.references :course_chapter, foreign_key: true
      t.string :title, null: false
      t.float :ordinal_number
      t.integer :lesson_attachments_count, default: 0
      t.timestamps
    end
  end
end
