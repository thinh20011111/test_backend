class AddCommentModerationToStatus < ActiveRecord::Migration[6.1]
  def up
    add_column :statuses, :comment_moderation, :string
    Status.unscoped.update_all(:comment_moderation => 'public')
    change_column_default :statuses, :comment_moderation, 'public'
  end

  def down
    remove_column :statuses, :comment_moderation
  end
end
