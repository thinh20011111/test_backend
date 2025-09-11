class CreateAccountSettings < ActiveRecord::Migration[6.1]
  def change
    create_table :account_settings do |t|
      t.references :account, null: false, foreign_key: true
      t.integer :allow_post_status, null: false
      t.integer :allow_view_status, null: false
      t.string :monitored_keywords, null: true, array: true, default: []
      t.integer :allow_tagging, null: false
      t.integer :allow_view_tagging, null: false
      t.boolean :review_tag_on_profile, default: false
      t.boolean :review_tag_on_feed, default: false
      t.timestamps
    end
  end
end
