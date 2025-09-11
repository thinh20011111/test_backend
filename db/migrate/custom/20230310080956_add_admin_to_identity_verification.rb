class AddAdminToIdentityVerification < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :identity_verifications, :from_account, column: :from_account_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :identity_verifications, :accounts, column: :from_account_id, on_delete: :cascade, validate: false
  end
end
