class RemoveInformationUsersToAccountGeneralInformation < ActiveRecord::Migration[6.1]
  def change
    safety_assured { remove_column :account_general_informations, :link_web, :string }
    safety_assured { remove_column :account_general_informations, :link_social, :string }
  end
end
