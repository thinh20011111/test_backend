class AddPayloadToPlace < ActiveRecord::Migration[6.1]
  def change
    add_column :places, :postal_code, :string
    add_column :places, :payload, :jsonb
    add_column :places, :country_code, :string
    add_column :places, :rank, :integer
    add_column :places, :total_score, :float
    add_column :places, :phone, :string
    add_column :places, :website, :string
    add_column :places, :state, :string
    add_column :places, :city, :string
    add_column :places, :street, :string
  end
end
