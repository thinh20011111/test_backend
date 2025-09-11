class AddSomeFieldToTransaction < ActiveRecord::Migration[6.1]
  def change
    add_column :transactions, :order_id, :bigint
    add_column :transactions, :status, :string
    add_column :transactions, :transaction_number, :bigint 
  end
end
