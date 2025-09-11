class AddFollowToGroupAccount < ActiveRecord::Migration[6.1]
  def change
    add_column :group_accounts, :follow, :boolean
    change_column_default :group_accounts, :follow, true
    GroupAccount.update_all(:follow => true)
  end
end
