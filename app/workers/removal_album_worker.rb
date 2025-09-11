# frozen_string_literal: true

class RemovalAlbumWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(album_id)
    Status.where(album_id: album_id).select(:id).reorder(nil).find_in_batches do |statuses|
      RemovalWorker.push_bulk(statuses) do |status|
        [status.id, redraft: true]
      end
    end
  end
end
