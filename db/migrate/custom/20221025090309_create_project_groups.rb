class CreateProjectGroups < ActiveRecord::Migration[6.1]
  def change
    create_table :project_groups do |t|
      t.references :project, null: false, foreign_key: true
      t.references :group, null: false, foreign_key: true
      t.timestamps
    end
  end
end
