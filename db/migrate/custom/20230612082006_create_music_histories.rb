class CreateMusicHistories < ActiveRecord::Migration[6.1]
  def change
    create_table :music_histories do |t|
      t.references :music,  null: false, foreign_key: true
      t.references :account,  null: false, foreign_key: true
      t.timestamps
    end
    add_index :music_histories, [:music_id, :account_id], unique: true
  end
end
