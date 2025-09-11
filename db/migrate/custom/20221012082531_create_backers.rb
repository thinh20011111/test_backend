class CreateBackers < ActiveRecord::Migration[6.1]
  def change
    create_table :backers do |t|
      t.references :project, foreign_key: true
      t.bigint :account_id
      t.float :donate_value
      t.timestamps
    end
  end
end
