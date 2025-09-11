class CreateSoundCollections < ActiveRecord::Migration[6.1]
  def change
    create_table :sound_collections do |t|
      t.references :page, column: :page_id, index: false, null: false, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.references :account, column: :account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :title, null: false
      t.integer :category, null: false
      t.integer :genres, null: false
      t.integer :moods, null: false
      t.integer :durations, null: false
      t.integer :vocals, null: false
      t.integer :tempos, null: false
      t.string :url
      t.timestamps
    end
  end
end
