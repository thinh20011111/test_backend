class AddForeignKeyToUserMenus < ActiveRecord::Migration[7.0]
  def change
    add_foreign_key :user_menus, :users, column: :user_id, validate: false
    add_foreign_key :user_menus, :admin_menus, column: :admin_menu_id, validate: false
  end
end
