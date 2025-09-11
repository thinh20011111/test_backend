class AddCancelReasonToOrder < ActiveRecord::Migration[6.1]
  def change
    add_column :orders, :cancel_reason_id, :bigint, null: true
  end
end
