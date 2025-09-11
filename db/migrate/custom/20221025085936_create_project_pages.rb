class CreateProjectPages < ActiveRecord::Migration[6.1]
  def change
    create_table :project_pages do |t|
      t.references :project, null: false, foreign_key: true
      t.references :page, null: false, foreign_key: true
      t.timestamps
    end
  end
end
