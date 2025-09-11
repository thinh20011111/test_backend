class AddCategoryToCampaign < ActiveRecord::Migration[6.1]
  def change
    add_column :campaigns, :campaign_category, :string, null: true
    add_column :campaigns, :banner_id_2, :bigint, null: true
    add_column :campaigns, :banner_id_3, :bigint, null: true
  end
end
