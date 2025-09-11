class AddSomeFieldToProduct < ActiveRecord::Migration[6.1]
  def change
    add_column :products, :weight_package, :integer
    add_column :products, :length_package, :integer
    add_column :products, :width_package, :integer
    add_column :products, :height_package, :integer
  end
end
