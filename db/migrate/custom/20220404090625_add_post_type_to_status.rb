class AddPostTypeToStatus < ActiveRecord::Migration[6.1]
  def change
    add_column :statuses, :post_type, :string, null: true
  end
end
