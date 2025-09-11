class AddScoreToPageAccounts < ActiveRecord::Migration[7.0]
  def change
    add_column :page_accounts, :score, :integer, default: 0
  end
end
