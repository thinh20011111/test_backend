class AddIdentityVerificationToPage < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    add_column :pages, :identity_verification, :boolean
    change_column_default :pages, :identity_verification, false
    Page.update_all(:identity_verification => false)

    add_column :pages, :certified, :boolean
    change_column_default :pages, :certified, false
    Page.update_all(:certified => false)

    add_reference :pages, :account_holder, column: :account_holder_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :pages, :accounts, column: :account_holder_id, on_delete: :cascade, validate: false
  end

  def down
    remove_column :pages, :identity_verification
    remove_column :pages, :certified
    remove_column :pages, :account_holder_id
  end
end
