class CreateOrders < ActiveRecord::Migration[6.1]
  def change
    create_table :orders do |t|
      t.references :account, foreign_key: true
      t.references :page, foreign_key: true
      t.bigint :delivery_address_id
      t.bigint :shipping_method_id
      t.float :delivery_fee
      t.float :subtotal
      t.float :order_total
      t.string :status
      t.string :note
      t.timestamps
    end
  end
end
