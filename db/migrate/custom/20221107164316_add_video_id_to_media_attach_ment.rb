class AddVideoIdToMediaAttachMent < ActiveRecord::Migration[6.1]
  def change
    add_column :media_attachments, :video_id, :string
  end
end
