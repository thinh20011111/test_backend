class AddColumnCustomCommentCount < ActiveRecord::Migration[7.0]
  def change
    add_column :status_stats, :custom_comment_count, :integer
  end
end
