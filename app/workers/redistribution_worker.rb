# frozen_string_literal: true

class RedistributionWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  include Redisable

  def perform(status_id, redistribution = true)
    RedisLock.acquire(redis: $redis, key: "distribute:#{status_id}", autorelease: 5.minutes.seconds) do |lock|
      if lock.acquired?
        @status = Status.find(status_id)

        Notification.where(activity: @status).where.not(type: :created_status).delete_all
        @status.delete_gorse
        UserRedisSearch.remove_all(@status.id)

        # FanOutOnWriteService.new.call(@status) if redistribution
        TextClassificationWorker.perform_async(status_id)
      else
        raise Mastodon::RaceConditionError
      end
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
