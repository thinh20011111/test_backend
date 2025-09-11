class AddPermissionToGroupMember < ActiveRecord::Migration[6.1]
  def change
    add_column :group_accounts, :requires_post_approval, :boolean
    GroupAccount.unscoped.update_all(:requires_post_approval => true)
    change_column_default :group_accounts, :requires_post_approval, true
  end
end
