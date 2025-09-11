class AddSomeFieldsToBookmark < ActiveRecord::Migration[6.1]
  def change
    add_column :bookmarks, :entity_id, :bigint, null: true
    add_column :bookmarks, :entity_type, :string, null: true
    add_column :bookmarks, :bookmark_collection_id, :bigint, null: true
    safety_assured { remove_column :bookmarks, :status_id }
  end
end
