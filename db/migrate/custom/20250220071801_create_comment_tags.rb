class CreateCommentTags < ActiveRecord::Migration[7.0]
  def change
    create_table :comment_tags do |t|
      t.references :comment, foreign_key: {on_delete: :cascade }, null: false
      t.references :account, foreign_key: {on_delete: :cascade }, null: false
      t.bigint :entity_id
      t.string :entity_type
      t.string :mentions_status, default: 'pending'
      t.timestamps
    end
  end
end
