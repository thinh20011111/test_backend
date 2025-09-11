class AddCountValuesToProductAttribute < ActiveRecord::Migration[6.1]
  def change
    add_column :product_attributes, :count_values, :integer
    add_column :product_attributes, :list_units, :string, array: true
    add_column :product_attribute_informations, :unit, :string
  end
end
