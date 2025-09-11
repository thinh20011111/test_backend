class AddAccountApproveToPageIdentityVerifications < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :page_identity_verifications, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :page_identity_verifications, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
  end
end
