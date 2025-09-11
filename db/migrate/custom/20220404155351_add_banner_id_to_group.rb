class AddBannerIdToGroup < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :groups, :banner, column: :banner_id, index: {algorithm: :concurrently}, null: true
  end
end
