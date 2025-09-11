class AddColumnFailReasonToScheduledStatus < ActiveRecord::Migration[7.0]
  def change
    add_column :scheduled_statuses, :fail_reason, :string
  end
end
