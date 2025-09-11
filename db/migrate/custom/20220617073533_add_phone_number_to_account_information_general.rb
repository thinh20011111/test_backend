class AddPhoneNumberToAccountInformationGeneral < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!

  def change
    add_column :account_general_informations, :phone_number, :string
    add_index :account_general_informations, :phone_number, unique: true, algorithm: :concurrently
  end
end
