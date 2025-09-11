class CreateProjectHosts < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    create_table :project_hosts do |t|
      t.references :project, foreign_key: {on_delete: :cascade }, null: false
      t.references :account,  foreign_key: {on_delete: :cascade }, null: false, unique: true
      t.timestamps
    end
    add_reference :project_hosts, :page_owner, column: :page_owner_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :project_hosts, :pages, column: :page_owner_id, on_delete: :cascade, validate: false
  end
end
