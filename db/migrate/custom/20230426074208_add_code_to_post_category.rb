class AddCodeToPostCategory < ActiveRecord::Migration[6.1]
  def change
    add_column :post_categories, :code, :string
  end
end
