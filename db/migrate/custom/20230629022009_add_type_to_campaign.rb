class AddTypeToCampaign < ActiveRecord::Migration[6.1]
  def change
    add_column :campaigns, :campaign_type, :string
  end
end
