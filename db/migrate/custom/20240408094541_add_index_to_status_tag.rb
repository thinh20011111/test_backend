class AddIndexToStatusTag < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  def change
    add_index :statuses_tags, :tag_id, algorithm: :concurrently
    add_index :statuses_tags, :status_id, algorithm: :concurrently
    add_index :statuses_tags, [:tag_id, :status_id], unique: true, algorithm: :concurrently
  end
end
