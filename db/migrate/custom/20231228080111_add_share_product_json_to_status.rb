class AddShareProductJsonToStatus < ActiveRecord::Migration[6.1]
  def change
    add_column :statuses, :share_product_or_course, :jsonb
  end
end
