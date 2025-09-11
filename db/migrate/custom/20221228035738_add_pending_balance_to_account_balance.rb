class AddPendingBalanceToAccountBalance < ActiveRecord::Migration[6.1]
  def up
    add_column :account_balances, :pending_balance, :bigint
    change_column_default :account_balances, :pending_balance, 0
    AccountBalance.update_all(:pending_balance => 0)
  end

  def down
    remove_column :account_balances, :pending_balance
  end
end
