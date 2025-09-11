class CreateShortcuts < ActiveRecord::Migration[6.1]
  def change
    create_table :shortcuts do |t|
      t.references :account, null: false
      t.string :url, null: false
      t.string :icon, null: false
      t.string :name, null: false 
      t.timestamps
    end
  end
end
