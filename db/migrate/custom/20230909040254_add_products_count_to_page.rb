class AddProductsCountToPage < ActiveRecord::Migration[6.1]
  def up
    add_column :pages, :products_count, :integer
    change_column_default :pages, :products_count, 0
    page_ids = Product.all.pluck(:page_id).uniq
    Page.where(id: page_ids).find_in_batches do |pages|
      pages.each do |page|
        products_count = Product.where(page_id: page.id).pluck(:id).size
        page.update!(products_count: products_count)
      end
    end
  end

  def down
    remove_column :pages, :products_count
  end
end
