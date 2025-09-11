class RemoveUniqueIndexFromMusicHistories < ActiveRecord::Migration[7.0]
  def up
    remove_index :music_histories, column: [:music_id, :account_id], unique: true
  end

  def down
    add_index :music_histories, [:music_id, :account_id], unique: true
  end
end
