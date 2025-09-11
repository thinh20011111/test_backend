class AddWatchCountToPage < ActiveRecord::Migration[7.0]
  def change
    add_column :pages, :watches_count, :bigint
    change_column_default :pages, :watches_count, 0
    Page.where(is_place: false).update_all(:watches_count => 0)
  end
end
