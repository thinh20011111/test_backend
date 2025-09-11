class AddApproveAllMemberPostsToGroup < ActiveRecord::Migration[6.1]
  def change
    add_column :groups, :requires_post_approval, :boolean
    Group.unscoped.update_all(:requires_post_approval => true)
    change_column_default :groups, :requires_post_approval, true
  end
end
