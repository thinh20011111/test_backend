# frozen_string_literal: true

class Scheduler::DeleteEventDueDateScheduler
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  include Redisable

  sidekiq_options retry: 0

  def perform
    batch_size = 200
    Distribution.where(entity: Event.where(end_time: Time.zone.at(0)..Time.zone.now)).select(:id, :key, :entity_id).find_each(batch_size: batch_size) do |distribute|
      redis.zrem(distribute.key, distribute.entity_id)
    end
    Distribution.where(entity: Event.where(end_time: Time.zone.at(0)..Time.zone.now)).delete_all
  end
end
