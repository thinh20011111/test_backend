class AddPageToAccountGeneralInformation < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    safety_assured { remove_column :account_general_informations, :place_live_id }
    safety_assured { remove_column :account_general_informations, :hometown_id }
    add_reference :account_general_informations, :place_live, column: :place_live_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :account_general_informations, :pages, column: :place_live_id, on_delete: :cascade, validate: false
    add_reference :account_general_informations, :hometown, column: :hometown_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :account_general_informations, :pages, column: :hometown_id, on_delete: :cascade, validate: false
  end
end
