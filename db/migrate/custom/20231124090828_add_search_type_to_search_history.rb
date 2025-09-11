class AddSearchTypeToSearchHistory < ActiveRecord::Migration[6.1]
  def change
    add_column :search_histories, :search_type, :string
  end
end
