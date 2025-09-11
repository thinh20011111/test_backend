class UpdateUniqueStatusSeries < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    remove_index :status_series, :status_id
    add_index :status_series, [:status_id, :series_id], unique: true, algorithm: :concurrently
  end
end
