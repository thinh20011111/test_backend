class CreateComments < ActiveRecord::Migration[7.0]
  def change
    create_table :comments do |t|
      t.belongs_to :account, foreign_key: { on_delete: :cascade }, null: false
      t.belongs_to :status, foreign_key: { on_delete: :cascade }, null: false
      t.belongs_to :page_owner, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.text :text
      t.boolean :sensitive, default: false
      t.boolean :rate_limit, default: false
      t.belongs_to :in_reply_to, foreign_key: { to_table: :comments, on_delete: :cascade }, index: true, null: true
      t.jsonb :extra_body
      t.datetime :revised_at
      t.datetime :deleted_at
      t.timestamps
    end
  end
end
