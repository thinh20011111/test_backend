class AddVouchersToOrder < ActiveRecord::Migration[6.1]
  def change
    add_column :orders, :shop_voucher, :string, null: true
    add_column :orders, :emso_voucher, :string, null: true
    add_column :orders, :shipping_voucher, :string, null: true
  end
end
