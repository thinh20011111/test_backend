class AddDefaultPostTypeToStatus < ActiveRecord::Migration[7.0]
  def up
    change_column_default :statuses, :post_type, 'default'
    Status.where(post_type: nil).update_all(post_type: 'default')
  end

  def down
    change_column_default :statuses, :post_type, nil
    Status.where(post_type: 'default').update_all(post_type: nil)
  end
end
