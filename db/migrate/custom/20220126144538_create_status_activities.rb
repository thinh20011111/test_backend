class CreateStatusActivities < ActiveRecord::Migration[6.1]
  def change
    create_table :status_activities do |t|
      t.string :name, null: false
      t.string :url, null: true
      t.references :parent, index: true
      t.string :data_type, null: false
      t.timestamps
    end
  end
end
