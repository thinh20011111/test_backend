class AddSouceToDistribution < ActiveRecord::Migration[6.1]
  def change
    add_column :distributions, :source_id, :bigint
    add_column :distributions, :source_type, :string
  end
end
