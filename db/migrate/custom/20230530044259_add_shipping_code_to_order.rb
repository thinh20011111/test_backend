class AddShippingCodeToOrder < ActiveRecord::Migration[6.1]
  def change
    add_column :orders, :shipping_code, :string, unique: true, null: true
    add_column :orders, :shipping_status, :string, null: true
  end
end
