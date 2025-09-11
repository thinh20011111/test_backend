class CreatePlaylistHistories < ActiveRecord::Migration[6.1]
  def change
    create_table :playlist_histories do |t|
      t.references :playlist,  null: false, foreign_key: true
      t.references :account,  null: false, foreign_key: true
      t.timestamps
    end
    add_index :playlist_histories, [:playlist_id, :account_id], unique: true
  end
end
