class RemoveVerifyFromAccounts < ActiveRecord::Migration[6.1]
  def change
    safety_assured { remove_column :accounts, :verify, :boolean }
  end
end
