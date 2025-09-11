class CreateAdminMenus < ActiveRecord::Migration[7.0]
  def change
    create_table :admin_menus do |t|
      t.string :name
      t.string :code
    end
  end
end
