class CreateCommentStats < ActiveRecord::Migration[7.0]
  def change
    create_table :comment_stats do |t|
      t.belongs_to :comment, foreign_key: { on_delete: :cascade }, null: false
      t.bigint :replies_count, default: 0
      t.bigint :favourites_count, default: 0
      t.bigint :custom_likes_count, default: 0
      t.bigint :custom_hahas_count, default: 0
      t.bigint :custom_angrys_count, default: 0
      t.bigint :custom_loves_count, default: 0
      t.bigint :custom_sads_count, default: 0
      t.bigint :custom_wows_count, default: 0
      t.bigint :custom_yays_count, default: 0
      t.timestamps
    end
  end
end
