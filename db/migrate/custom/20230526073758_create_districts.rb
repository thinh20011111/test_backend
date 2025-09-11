class CreateDistricts < ActiveRecord::Migration[6.1]
  def change
    create_table :districts do |t|
      t.integer :district_id, null: false
      t.integer :province_id, null: false
      t.string :district_name, null: false
      t.integer :code
      t.integer :data_type
      t.string :name_extension, array: true, default: []
      t.integer :is_enable
      t.integer :support_type
      t.boolean :can_update_cod
      t.integer :status
      t.timestamps
    end
  end
end
