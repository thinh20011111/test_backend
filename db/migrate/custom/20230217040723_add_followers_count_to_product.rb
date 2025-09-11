class AddFollowersCountToProduct < ActiveRecord::Migration[6.1]
  def change
    add_column :products, :followers_count, :integer
    change_column_default :products, :followers_count, 0
    Product.update_all(:followers_count => 0)
  end
end
