class AddAllowRatingToOrder < ActiveRecord::Migration[6.1]
  def up
    add_column :orders, :allow_rating, :boolean
    change_column_default :orders, :allow_rating, true
    Order.update_all(:allow_rating => true)
    add_column :product_ratings, :allow_update_rating, :boolean
    change_column_default :product_ratings, :allow_update_rating, true
    ProductRating.update_all(:allow_update_rating => true)
    add_column :orders, :payment_time, :datetime
    add_column :orders, :shipping_time, :datetime
    add_column :orders, :delivered_time, :datetime
    add_column :orders, :finish_time, :datetime
    add_column :orders, :cancelled_time, :datetime

  end

  def down 
    remove_column :orders, :allow_rating
    remove_column :orders, :allow_update_rating
  end
end
