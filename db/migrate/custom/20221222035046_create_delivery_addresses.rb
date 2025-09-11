class CreateDeliveryAddresses < ActiveRecord::Migration[6.1]
  def change
    create_table :delivery_addresses do |t|
      t.references :account, foreign_key: true
      t.string :name, null: false
      t.string :phone_number, null: false
      t.string :addresses
      t.string :detail_addresses
      t.column  :location, :geometry
      t.timestamps
    end
  end
end
