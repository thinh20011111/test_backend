class CreateMusicCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :music_categories do |t|
      t.string :text
      t.string :avatar_url
      t.string :banner_url
      t.string :code
      t.string :color
      t.references  :parent_category, foreign_key: { to_table: :music_categories }
      t.timestamps
    end
  end
end
