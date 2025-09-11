class CreateBookmarkCollections < ActiveRecord::Migration[6.1]
  def change
    create_table :bookmark_collections do |t|
      t.references :account, foreign_key: true
      t.string :name, null: false
      t.timestamps
    end
  end
end
