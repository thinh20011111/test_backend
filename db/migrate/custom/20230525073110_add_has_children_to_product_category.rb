class AddHasChildrenToProductCategory < ActiveRecord::Migration[6.1]
  
  def up
    add_column :product_categories, :has_children, :boolean
    add_column :product_categories, :parent_tree, :string, array: true
    change_column_default :product_categories, :parent_tree, []
  end

  def down
    remove_column :product_categories, :has_children
    remove_column :product_categories, :parent_tree
  end
end
