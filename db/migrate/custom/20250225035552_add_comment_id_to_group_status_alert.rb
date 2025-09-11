class AddCommentIdToGroupStatusAlert < ActiveRecord::Migration[7.0]
  def change
    add_column :group_status_alerts, :comment_id, :bigint
    add_foreign_key :group_status_alerts, :comments, column: :comment_id, validate: false

    add_column :page_status_alerts, :comment_id, :bigint
    add_foreign_key :page_status_alerts, :comments, column: :comment_id, validate: false
    
  end
end
