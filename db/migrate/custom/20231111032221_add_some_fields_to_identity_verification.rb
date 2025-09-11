class AddSomeFieldsToIdentityVerification < ActiveRecord::Migration[6.1]
  def change
    add_column :identity_verifications, :name, :string
    add_column :identity_verifications, :phone_number, :string
  end
end
