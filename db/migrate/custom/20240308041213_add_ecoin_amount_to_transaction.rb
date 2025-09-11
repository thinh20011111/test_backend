class AddEcoinAmountToTransaction < ActiveRecord::Migration[6.1]
  def up
    add_column :transactions, :ecoin_amount, :bigint
    config_ecoin = ConfigEcoin.select(:id, :ecoin, :vnd).first
    Transaction.where(source_transaction: :deposit).each do |transaction|
      ecoin_amount = transaction.amount * config_ecoin.ecoin / config_ecoin.vnd
      transaction.update(ecoin_amount: ecoin_amount)
    end
  end

  def down
    safety_assured {remove_column :transactions, :ecoin_amount}
  end
end
