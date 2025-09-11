class CreateProjectsFollowers < ActiveRecord::Migration[6.1]
  def change
    create_table :projects_followers do |t|
      t.references :project, foreign_key: true
      t.bigint :account_id
      t.timestamps
    end
  end
end
