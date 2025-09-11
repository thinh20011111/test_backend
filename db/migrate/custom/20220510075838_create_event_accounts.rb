class CreateEventAccounts < ActiveRecord::Migration[6.1]
  def change
    create_table :event_accounts do |t|
      t.references :account, null: false, foreign_key: true
      t.references :event, null: false, foreign_key: true
      t.string :status, null: false
      t.timestamps
    end
  end
end
