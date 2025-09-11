class AddTransactionTypeToTransaction < ActiveRecord::Migration[7.0]
  def change
    add_column :transactions, :transaction_type, :string
    Transaction.where(source_transaction: :deposit).update_all(transaction_type: 'income')
    Transaction.where.not(source_transaction: :deposit).update_all(transaction_type: 'expense')
  end
end
