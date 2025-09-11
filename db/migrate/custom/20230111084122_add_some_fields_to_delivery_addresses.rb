class AddSomeFieldsToDeliveryAddresses < ActiveRecord::Migration[6.1]
  def change
    add_column :delivery_addresses, :address_type, :string
    add_column :delivery_addresses, :address_default, :boolean
  end
end
