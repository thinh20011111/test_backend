class AddReviewCountToPage < ActiveRecord::Migration[6.1]
  def up
    add_column :pages, :rating_product_count, :integer
    change_column_default :pages, :rating_product_count, 0
    Page.update_all(:rating_product_count => 0)
  end
  
  def down
    remove_column :pages, :rating_product_count
  end
end
