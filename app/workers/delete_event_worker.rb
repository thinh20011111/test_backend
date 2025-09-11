class DeleteEventWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(event_id)
    statuse_ids = Status.where(event_id: event_id).pluck(:id)
    RemovalWorker.push_bulk(statuse_ids) do |status_id|
      [status_id]
    end
  end
end
