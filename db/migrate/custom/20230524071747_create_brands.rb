class CreateBrands < ActiveRecord::Migration[6.1]
  def change
    create_table :brands do |t|
      t.string :name, null: false
      t.string :icon, null: true
      t.timestamps
    end

    add_index :brands, :name, unique: true
  end
end
