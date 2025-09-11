class CreateStatusBackgrounds < ActiveRecord::Migration[6.1]
  def change
    create_table :status_backgrounds do |t|
      t.string :name, null: false
      t.string :url, null: true
      t.jsonb :style, null: true
      t.timestamps
    end
  end
end
