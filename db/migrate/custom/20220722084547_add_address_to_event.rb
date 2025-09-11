class AddAddressToEvent < ActiveRecord::Migration[6.1]
  def change
    add_column :events, :address, :text
    add_column :events, :location, :geometry
    safety_assured { remove_column :events, :place_id }
  end
end
