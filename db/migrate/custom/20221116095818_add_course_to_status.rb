class AddCourseToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :course, column: :course_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :courses, column: :course_id, on_delete: :cascade, validate: false
    add_reference :statuses, :shared_course, column: :shared_course_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :courses, column: :shared_course_id, on_delete: :cascade, validate: false
  end
end
