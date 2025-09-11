class AddStatusesCountToAlbum < ActiveRecord::Migration[6.1]
  def change
    add_column :albums, :statuses_count, :integer
  end
end
