class CreateCommentFavourites < ActiveRecord::Migration[7.0]
  def change
    create_table :comment_favourites do |t|
      t.belongs_to :account, foreign_key: { on_delete: :cascade }, null: false
      t.belongs_to :favourite, foreign_key: { on_delete: :cascade }
      t.belongs_to :comment, foreign_key: { on_delete: :cascade }
      t.belongs_to :page, foreign_key: { on_delete: :cascade }
      t.string :custom_vote_type
      t.timestamps
    end
  end
end
