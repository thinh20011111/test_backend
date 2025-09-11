class AddProjectToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :project, column: :project_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :projects, column: :project_id, on_delete: :cascade, validate: false
  end
end
