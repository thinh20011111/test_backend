class AddResetPasswordRequiredToAccount < ActiveRecord::Migration[6.1]
  def up
    add_column :accounts, :reset_password_required, :boolean
    change_column_default :accounts, :reset_password_required, false
    Account.update_all(:reset_password_required => false)
  end

  def down
    remove_column :accounts, :reset_password_required
  end
end
