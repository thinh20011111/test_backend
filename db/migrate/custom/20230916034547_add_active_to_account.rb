class AddActiveToAccount < ActiveRecord::Migration[6.1]
  def up
    add_column :accounts, :active, :boolean
    change_column_default :accounts, :active, true
    Account.update_all(:active => true)
  end

  def down
    remove_column :accounts, :active
  end
end
