class CreateBankAccounts < ActiveRecord::Migration[6.1]
  def change
    create_table :bank_accounts do |t|
      t.references :account, foreign_key: true
      t.string :title, null: false
      t.string :identity_verification_number, null: false
      t.bigint :bank_id, null: false
      t.string :bank_type, null: false
      t.bigint :bank_branch_id, null: false
      t.string :bank_account_number, null: false
      t.string :full_name_in_bank, null: false
      t.boolean :default
      t.string :status
      t.timestamps
    end
  end
end
