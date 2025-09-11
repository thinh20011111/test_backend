class AddFriendCountToAccountStat < ActiveRecord::Migration[6.1]
  def change
    add_column :account_stats, :friends_count, :bigint
    AccountStat.unscoped.update_all(:friends_count => 0)
    change_column_default :account_stats, :friends_count, 0
  end
end
