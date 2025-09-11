class AdAvatarIdToAccount < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :accounts, :banner, column: :banner_id, index: {algorithm: :concurrently}, null: true
    add_reference :accounts, :avatar, column: :avatar_id, index: {algorithm: :concurrently}, null: true
  end
end
