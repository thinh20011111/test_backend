class CreatePlaylistCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :playlist_categories do |t|
      t.references :playlist,  null: false, foreign_key: true
      t.references :music_category,  null: false, foreign_key: true
      t.timestamps
    end
    add_index :playlist_categories, [:playlist_id, :music_category_id], unique: true
  end
end
