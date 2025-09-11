class AddEarnMoneyToAccount < ActiveRecord::Migration[6.1]
  def up
    add_column :accounts, :earn_money, :boolean
    change_column_default :accounts, :earn_money, false
    Account.update_all(:earn_money => false)
    add_column :accounts, :identity_verification, :boolean
    change_column_default :accounts, :identity_verification, false
    Account.update_all(:identity_verification => false)
  end

  def down
    remove_column :accounts, :earn_money
    remove_column :accounts, :identity_verification
  end
end
