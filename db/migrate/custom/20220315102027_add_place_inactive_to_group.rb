class AddPlaceInactiveToGroup < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_column :groups, :inactivate_reason, :integer
    add_reference :groups, :place, index: {algorithm: :concurrently}
  end
end
