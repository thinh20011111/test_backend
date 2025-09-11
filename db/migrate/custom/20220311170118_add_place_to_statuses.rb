class AddPlaceToStatuses < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :place, index: {algorithm: :concurrently}
  end
end
