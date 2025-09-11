class AddOverlayToMediaAttachment < ActiveRecord::Migration[6.1]
  def change
    add_attachment :media_attachments, :overlay
  end
end
