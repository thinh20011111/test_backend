class AddInformationUserToAccountGeneralInformation < ActiveRecord::Migration[6.1]
  def change
    add_column :account_general_informations, :link_web, :string,  unique: true
    add_column :account_general_informations, :link_social, :string,  unique: true
  end
end
