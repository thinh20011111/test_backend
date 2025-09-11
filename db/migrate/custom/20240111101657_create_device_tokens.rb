class CreateDeviceTokens < ActiveRecord::Migration[6.1]
  def change
    create_table :device_tokens do |t|
      t.references :account, null: false, foreign_key: true
      t.string :device_id
      t.string :device_token
      t.string :platform
      t.timestamps
    end
    add_index :device_tokens, [:account_id, :device_id], unique: true
  end
end
