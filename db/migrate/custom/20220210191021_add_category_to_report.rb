class AddCategoryToReport < ActiveRecord::Migration[6.1]
  def change
    add_column :reports, :category, :smallint
  end
end
