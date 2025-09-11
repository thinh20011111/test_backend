class CreateProjects < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    create_table :projects do |t|
      t.references :account, foreign_key: true
      t.string :title, null: false
      t.string :description_project, null: false
      t.string :description_company, null: false
      t.bigint :category_id, null: false
      t.bigint :banner_id
      t.string :plan, null: false
      t.float :target_value, null: false
      t.float :real_value, default: 0.0
      t.datetime :start_date, null: false
      t.datetime :due_date, null: false
      t.integer :followers_count, default: 0
      t.integer :backers_count, default: 0
      t.text :status
      t.timestamps
    end
    add_reference :projects, :page_owner, column: :page_owner_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :projects, :pages, column: :page_owner_id, on_delete: :cascade, validate: false
  end
end
