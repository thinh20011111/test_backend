class CreateAccountBalances < ActiveRecord::Migration[6.1]
  def change
    create_table :account_balances do |t|
      t.references :account, foreign_key: true
      t.bigint :balance, default: 0
      t.timestamps
    end
  end
end
