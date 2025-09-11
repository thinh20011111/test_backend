class AddTimestampsToProvince < ActiveRecord::Migration[6.1]
  def change
    add_column :provinces, :created_at, :datetime
    add_column :provinces, :updated_at, :datetime
  end
end
