class AddEarnMoneyToGroup < ActiveRecord::Migration[6.1]
  def up
    add_column :groups, :earn_money, :boolean
    change_column_default :groups, :earn_money, false
    Page.update_all(:earn_money => false)
  end

  def down
    remove_column :groups, :earn_money
  end
end
