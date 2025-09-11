class AddAttachmentLinkedToMediaAttachment < ActiveRecord::Migration[6.1]
  def up
    add_column :media_attachments, :attachment_linked, :boolean
    change_column_default :media_attachments, :attachment_linked, false
  end

  def down
    safety_assured { remove_column :media_attachments, :attachment_linked }
  end
end
