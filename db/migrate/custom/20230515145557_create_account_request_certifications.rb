class CreateAccountRequestCertifications < ActiveRecord::Migration[6.1]
  def up
    create_table :account_request_certifications do |t|
      t.references :account, foreign_key: true
      t.text :description, null: false
      t.string :status, null: false
      t.references :staff, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :note
      t.timestamps
    end

    add_column :accounts, :certified, :boolean
    change_column_default :accounts, :certified, false
    Account.update_all(:certified => false)
  end

  def down
    drop_table :account_request_certifications
    remove_column :accounts, :certified
  end
end
