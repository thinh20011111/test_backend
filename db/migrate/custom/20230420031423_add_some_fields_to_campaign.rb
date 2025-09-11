class AddSomeFieldsToCampaign < ActiveRecord::Migration[6.1]
  def change
    add_column :campaigns, :status, :string
    add_column :campaigns, :position, :float
  end
end
