class AddIsShopToPage < ActiveRecord::Migration[6.1]
  def up
    add_column :pages, :is_shop, :boolean
    change_column_default :pages, :is_shop, false
    page_ids = Product.pluck(:page_id).uniq
    Page.where(id: page_ids).update_all(is_shop: true)
  end

  def down
    remove_column :pages, :is_shop
  end
end
