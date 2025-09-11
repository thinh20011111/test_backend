class CreateMusicAuthors < ActiveRecord::Migration[6.1]
  def change
    create_table :music_authors do |t|
      t.references :music,  null: false, foreign_key: true
      t.references :account,  null: false, foreign_key: true
      t.timestamps
    end
  end
end
