class CreateCourseHosts < ActiveRecord::Migration[6.1]
  def change
    create_table :course_hosts do |t|
      t.references :course, foreign_key: {on_delete: :cascade }, null: false
      t.references :account,  foreign_key: {on_delete: :cascade }, null: false, unique: true
      t.references :page_owner, column: :page_owner_id, index: false, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.timestamps
    end
  end
end
