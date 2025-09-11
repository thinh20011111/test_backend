# frozen_string_literal: true

class UpdateVisibilityAlbumWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(album_id)
    @album = Album.find(album_id)
    Status.where(album_id: @album[:id]).update(visibility: @album[:visibility])
    @media_attachments = MediaAttachment.where(album_id: @album[:id])
    @media_attachments.each do |media_attachment|
      media_attachment.status_media.update(visibility: @album[:visibility])
    end
  end
end
