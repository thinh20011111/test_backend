class AddShopMallToPage < ActiveRecord::Migration[6.1]
  def up
    add_column :pages, :shop_mall, :boolean
    change_column_default :pages, :shop_mall, false
    Page.update_all(shop_mall: false)
  end

  def down
    safety_assured { remove_column :pages, :shop_mall }
  end
end
