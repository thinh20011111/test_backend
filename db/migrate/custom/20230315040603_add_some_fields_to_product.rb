class AddSomeFieldsToProduct < ActiveRecord::Migration[6.1]
  def up
    add_column :products, :is_active, :boolean
    change_column_default :products, :is_active, true
    Product.update_all(:is_active => true)
  end

  def down
    remove_column :products, :is_active
  end
end
