class AddIndexToStatusesOnCourseIdAndId < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  def change
    add_index :statuses, [:course_id, :id], name: "index_statuses_on_course_id_id_desc", algorithm: :concurrently
  end
end
