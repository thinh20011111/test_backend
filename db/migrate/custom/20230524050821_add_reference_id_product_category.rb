class AddReferenceIdProductCategory < ActiveRecord::Migration[6.1]
  def change
    add_column :product_categories, :reference_id, :bigint
  end
end
