class CreateSonglistMusics < ActiveRecord::Migration[6.1]
  def change
    create_table :songlist_musics do |t|
      t.references :music, null: false, foreign_key: true
      t.references :songlist, null: false, foreign_key: true
      t.float :position, default: 0
      t.timestamps
    end
  end
end
