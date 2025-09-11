class AddStatusToScheduledStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :scheduled_statuses, :status, index: {algorithm: :concurrently}
  end
end
