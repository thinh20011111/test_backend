class AddPageTypeToPage < ActiveRecord::Migration[6.1]
  def up
    add_column :pages, :page_type, :string
    add_column :pages, :page_purpose, :string
    Page.where(is_shop: true).update_all(page_type: 'personal', page_purpose: 'sell_products')
    Page.where.not(is_shop: true).update_all(page_purpose: 'page')
    safety_assured { remove_column :pages, :is_shop }
  end

  def down
    remove_column :pages, :page_type
    remove_column :pages, :page_purpose
  end
end
