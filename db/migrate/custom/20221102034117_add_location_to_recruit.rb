class AddLocationToRecruit < ActiveRecord::Migration[6.1]
  def change
    add_column :recruits, :address, :text
    add_column :recruits, :location, :geometry
    safety_assured {remove_column :recruits, :place_id}
  end
end