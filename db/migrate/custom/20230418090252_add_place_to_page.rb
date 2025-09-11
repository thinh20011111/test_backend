class AddPlaceToPage < ActiveRecord::Migration[6.1]
  def change
    add_column :pages, :is_place, :boolean
    change_column_default :pages, :is_place, false
    Page.where.not(place_id: nil).update_all(:is_place => true)
  end
end
