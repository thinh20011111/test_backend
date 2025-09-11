class AddPrivateCoverImageURLToGroup < ActiveRecord::Migration[6.1]
  def up
    add_column :groups, :is_private, :boolean
    add_column :groups, :is_visible, :boolean
    add_column :groups, :is_archived, :boolean
    add_attachment :groups, :cover_image, null: true

    change_column_default :groups, :is_private, false
    change_column_default :groups, :is_visible, true
    change_column_default :groups, :is_archived, false
  end

  def down
    remove_column :groups, :is_private
    remove_column :groups, :is_visible
    remove_column :groups, :is_archived
    remove_attachment :groups, :cover_image
  end
end
