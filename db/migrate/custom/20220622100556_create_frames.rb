class CreateFrames < ActiveRecord::Migration[6.1]
  def change
    create_table :frames do |t|
      t.string :name, null: false
      t.string :url, null: true
      t.timestamps
    end
  end
end
