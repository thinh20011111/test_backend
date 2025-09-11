class CreateWards < ActiveRecord::Migration[6.1]
  def change
    create_table :wards do |t|
      t.string :ward_code, null: false
      t.integer :district_id, null: false
      t.string :ward_name, null: false
      t.string :name_extension, array: true, default: []
      t.integer :support_type
      t.integer :deliver_type
      t.boolean :can_update_cod
      t.integer :status
      t.timestamps
    end
  end
end
