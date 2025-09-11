class AddUniqueTypeToWatchHistory < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    # add_index :watch_histories, [:account_id, :status_id, :action_type], unique: true, algorithm: :concurrently, name: 'unique_watch_history_index'
  end
end
