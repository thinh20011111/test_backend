class AddIndexEntityIdToStatusTag < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  def change
    add_index :status_tags, :entity_id, algorithm: :concurrently
    add_index :statuses, :backdated_timestamp, algorithm: :concurrently
  end
end
