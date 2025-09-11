class CreateProvinces < ActiveRecord::Migration[6.1]
  def change
    create_table :provinces do |t|
      t.integer :__gid
      t.string :name
      t.string :code
      t.column :geometry, :geometry
      t.column :center_point, :geometry
    end
  end
end
