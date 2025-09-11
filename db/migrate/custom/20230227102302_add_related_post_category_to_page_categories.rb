class AddRelatedPostCategoryToPageCategories < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    add_column :page_categories, :related_category, :string, array: true
    add_column :statuses, :related_category, :string, array: true
    change_column_default :page_categories, :related_category, []
    change_column_default :statuses, :related_category, [] 
  end
  
  def down
    remove_column :page_categories, :related_category
    remove_column :statuses, :related_category
  end

end
