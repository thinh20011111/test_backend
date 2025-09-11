class AddEarnMoneyToPage < ActiveRecord::Migration[6.1]
  def up
    add_column :pages, :earn_money, :boolean
    change_column_default :pages, :earn_money, false
    Page.update_all(:earn_money => false)
  end

  def down
    remove_column :pages, :earn_money
  end
end
