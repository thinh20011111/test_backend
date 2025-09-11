# frozen_string_literal: true

class RemovalEventDistributionWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(event_id)
    event = Event.find(event_id)
    if event.end_time < Time.current
      timeline_key = 'suggestion:event'
      $redis.zrem(timeline_key, event_id)
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
