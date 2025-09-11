class AddPositionToMediaAttachment < ActiveRecord::Migration[6.1]
  def change
    add_column :media_attachments, :position, :float
  end
end
