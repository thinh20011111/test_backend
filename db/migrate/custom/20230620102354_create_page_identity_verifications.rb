class CreatePageIdentityVerifications < ActiveRecord::Migration[6.1]
  def change
    create_table :page_identity_verifications do |t|
      t.references :account, foreign_key: true
      t.references :page, foreign_key: true
      t.string :status, null: false
      t.string :note
      t.string :tax_code
      t.string :company
      t.references :business_registration, column: :business_registration_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.references :from_account,  column: :from_account_id, index: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.timestamps
    end
    
  end
end
