class AddFromAccountToEarnMoney < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :earn_moneys, :from_account, column: :from_account_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :earn_moneys, :accounts, column: :from_account_id, on_delete: :cascade, validate: false
  end
end
