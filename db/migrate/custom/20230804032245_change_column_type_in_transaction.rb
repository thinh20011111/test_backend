class ChangeColumnTypeInTransaction < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    # add_column :transactions, :new_order_id, :string

    # Transaction.reset_column_information
    # Transaction.find_each do |record|
    #   record.update(new_column_name: record.order_id)
    # end

    # safety_assured { remove_column :transactions, :order_id }
    # add_column :transactions, :order_id, :string
    # Transaction.reset_column_information
    # Transaction.find_each do |record|
    #   record.update(order_id: record.new_column_name)
    # end
  end

  def down
    safety_assured { remove_column :transactions, :new_order_id }
  end
end
