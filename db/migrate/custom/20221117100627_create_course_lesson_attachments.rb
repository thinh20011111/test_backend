class CreateCourseLessonAttachments < ActiveRecord::Migration[6.1]
  def change
    create_table :course_lesson_attachments do |t|
      t.references :course_lesson, foreign_key: true
      t.references :attachment, column: :attachment_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.timestamps
    end
  end
end
