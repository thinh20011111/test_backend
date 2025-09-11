class CreateRecruits < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    create_table :recruits do |t|
      t.references :account, null: false, foreign_key: true
      t.references :page, null: true, foreign_key: true
      t.text :banner_url
      t.string :title, null: false
      t.bigint :recruit_category_id, null: false
      t.text :job_description, null: false
      t.text :company_description, null: false
      t.text :requirement, null: false
      t.text :benefits, null: false
      t.text :work_experience
      t.integer :working_form
      t.integer :level
      t.integer :recruitments_count
      t.integer :gender
      t.float :salary_min
      t.float :salary_max
      t.datetime :due_date
      t.integer :followers_count, default: 0
      t.integer :candidates_count, default: 0
      t.integer :visibility, null: false, default: 0
      t.references :place, index: false, null: true, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.timestamps
    end
    add_reference :recruits, :page_owner, column: :page_owner_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :recruits, :pages, column: :page_owner_id, on_delete: :cascade, validate: false
  end
end
