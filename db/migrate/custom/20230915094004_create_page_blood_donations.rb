class CreatePageBloodDonations < ActiveRecord::Migration[6.1]
  def change
    create_table :page_blood_donations do |t|
      t.references :account, foreign_key: true
      t.references :page, foreign_key: true
      t.string :status, null: false
      t.string :note
      t.string :phone_number
      t.string :email
      t.references :from_account,  column: :from_account_id, index: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.timestamps
    end
  end
end
