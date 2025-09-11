class AddProcessingToComment < ActiveRecord::Migration[7.0]
  disable_ddl_transaction! 
  def up
    add_column :comments, :processing, :integer
    change_column_default :comments, :processing, 0

    Comment.update_all(
      :processing => 0,
    )
    add_column :comment_stats, :commenters_count, :integer
    change_column_default :comment_stats, :commenters_count, 0

    CommentStat.update_all(
      :commenters_count => 0,
    )

    add_reference :comments, :post_category, index: {algorithm: :concurrently}, null: true
    add_foreign_key :comments, :post_categories, column: :post_category_id, on_delete: :cascade, validate: false
    
  end

  def down
    remove_column :comments, :processing
    remove_column :comment_stats, :commenters_count
    remove_column :comments, :post_category_id
  end
end
