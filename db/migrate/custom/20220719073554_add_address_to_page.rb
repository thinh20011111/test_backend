class AddAddressToPage < ActiveRecord::Migration[6.1]
  def change
    add_column :pages, :address, :text
  end
end
