class AddNameCategoryToStatusBackgrounds < ActiveRecord::Migration[6.1]
  def change
    add_column :status_backgrounds, :category_name, :string
  end
end
