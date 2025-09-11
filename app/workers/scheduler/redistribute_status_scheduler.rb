# frozen_string_literal: true

class Scheduler::RedistributeStatusScheduler
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  include Redisable
  sidekiq_options retry: 0

  def perform
    Distribution.where(entity_type: 'Status', created_at: 3.days.ago..Time.now.utc).where.not(entity_id: WatchHistory.where(created_at: 7.days.ago..Time.now.utc).select(:status_id)).find_in_batches do |distributions|
      distributions.each do |distribution|
        redis.zadd(distribution.key, distribution.score, distribution.entity_id)
      end
    end
  end
end
