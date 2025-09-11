class AddRatingCountToProduct < ActiveRecord::Migration[6.1]
  def up
    add_column :products, :rating_count, :integer
    change_column_default :products, :rating_count, 0
    add_column :products, :rating_sum, :integer
    change_column_default :products, :rating_sum, 0
  end

  def down
    remove_column :products, :rating_count
    remove_column :products, :rating_sum
  end
end
