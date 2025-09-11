class AddSettingToGroup < ActiveRecord::Migration[6.1]
  def up
    add_column :groups, :post_permission_setting, :string
    Group.unscoped.update_all(:post_permission_setting => 'NONE')
    change_column_default :groups, :post_permission_setting, 'NONE'

    add_column :groups, :post_approval_setting, :string
    Group.unscoped.update_all(:post_approval_setting => 'NONE')
    change_column_default :groups, :post_approval_setting, 'NONE'
  end

  def down
    remove_column :groups, :post_permission_setting
    remove_column :groups, :post_approval_setting
  end
end
