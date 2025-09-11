class AddMomentCountToAccountStat < ActiveRecord::Migration[6.1]
  def up
    add_column :account_stats, :moments_count, :bigint
    change_column_default :account_stats, :moments_count, 0
    AccountStat.update_all(:moments_count => 0)

    add_column :pages, :moments_count, :bigint
    change_column_default :pages, :moments_count, 0
    Page.update_all(:moments_count => 0)

    add_column :groups, :moments_count, :bigint
    change_column_default :groups, :moments_count, 0
    Group.update_all(:moments_count => 0)

    # change_column_null :account_stats, :moments_count, false
  end

  def down
    remove_column :account_stats, :moments_count
    remove_column :pages, :moments_count
    remove_column :groups, :moments_count
  end
end
