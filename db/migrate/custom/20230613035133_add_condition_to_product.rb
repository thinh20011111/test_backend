class AddConditionToProduct < ActiveRecord::Migration[6.1]
  def change
    add_column :products, :pre_order, :boolean
    add_column :products, :condition, :string
    add_column :products, :days_to_ship, :integer
  end
end
