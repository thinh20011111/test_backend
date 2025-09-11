class AddPostIdToStatus < ActiveRecord::Migration[6.1]
  def up
    add_column :statuses, :post_id, :string, unique: true
    safety_assured { remove_column :statuses, :forbidden_words}
  end

  def down
    safety_assured { remove_column :statuses, :post_id }
  end
end
