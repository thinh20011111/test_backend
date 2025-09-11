class AddBannerToSound < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :sounds, :banner, column: :banner_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :sounds, :media_attachments, column: :banner_id, on_delete: :cascade, validate: false
    add_reference :sounds, :account_approve, column: :account_approve_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :sounds, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false

    add_column :sounds, :status, :string
    Sound.unscoped.in_batches do |relation|
      relation.update_all(status: "pending")
      sleep(0.01)
    end
    change_column_default :sounds, :status, "pending"
  end

  def down
    remove_column :sounds, :status
    remove_column :sounds, :banner_id
    remove_column :sounds, :account_approve_id
  end
end
