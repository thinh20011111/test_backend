# frozen_string_literal: true

module AttachmentLinkedConcern
  extend ActiveSupport::Concern

  included do
    after_commit :update_attachment_linked
  end

  def update_attachment_linked
    if respond_to?(:media_attachments) && media_attachments.present?
      media_attachments.update_all(attachment_linked: true)
    else
      media_ids = attachment_linked_media_ids
      if media_ids.present?
        MediaAttachment.where(id: media_ids).update_all(attachment_linked: true)
      end
    end
  end

  private

  def attachment_linked_media_ids
    []
  end
end
