class AddThemeToAccounts < ActiveRecord::Migration[6.1]
  def up
    add_column :accounts, :theme, :int
    change_column_default :accounts, :theme, 0
    Account.unscoped.update_all(:theme => 0)
  end

  def down
    remove_column :accounts, :theme
  end
end
