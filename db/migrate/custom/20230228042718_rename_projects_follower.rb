class RenameProjectsFollower < ActiveRecord::Migration[6.1]
  def up
    drop_table :projects_followers
    create_table :project_followers do |t|
      t.references :project, foreign_key: true
      t.references :account, foreign_key: true
      t.timestamps
    end
  end

  def down
    drop_table :project_followers
    create_table :projects_followers do |t|
      t.references :project, foreign_key: true
      t.references :account, foreign_key: true
      t.timestamps
    end
  end
end
