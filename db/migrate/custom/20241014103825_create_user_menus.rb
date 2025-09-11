class CreateUserMenus < ActiveRecord::Migration[7.0]
  def change
    create_table :user_menus do |t|
      t.integer :user_id
      t.integer :admin_menu_id
      t.timestamps
    end
  end
end
