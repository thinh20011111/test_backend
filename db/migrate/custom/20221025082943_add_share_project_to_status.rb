class AddShareProjectToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :shared_project, column: :shared_project_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :projects, column: :shared_project_id, on_delete: :cascade, validate: false
  end
end
