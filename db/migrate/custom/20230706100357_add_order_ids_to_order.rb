class AddOrderIdsToOrder < ActiveRecord::Migration[6.1]
  def up
    add_column :orders, :parent_order_id, :bigint
  end

  def down
    remove_column :orders, :parent_order_id
  end
end
