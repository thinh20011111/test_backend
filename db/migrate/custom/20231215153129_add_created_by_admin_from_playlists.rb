class AddCreatedByAdminFromPlaylists < ActiveRecord::Migration[6.1]
  def change
    add_column :playlists, :created_by_admin, :boolean
    change_column_default :playlists, :created_by_admin, false
    Playlist.update_all(created_by_admin: false)
    change_column_null :playlists, :page_owner_id, true
  end
end
