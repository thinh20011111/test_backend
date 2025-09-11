class CreateTransactions < ActiveRecord::Migration[6.1]
  def change
    create_table :transactions do |t|
      t.references :account, foreign_key: true
      t.references :target_account, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :note
      t.integer :source_transaction
      t.string :source_transaction_id
      t.bigint :amount
      t.string :token, unique:true
      t.timestamps
    end
    add_index :transactions, :source_transaction_id, unique: true
  end
end
