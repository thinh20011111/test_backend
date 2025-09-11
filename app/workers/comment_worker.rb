# frozen_string_literal: true

class CommentWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(status_id)
    RedisLock.acquire(redis: $redis, key: "comment:#{status_id}", autorelease: 5.minutes.seconds) do |lock|
      if lock.acquired?
        DistributeCommentService.new.call(Status.find(status_id))
      else
        raise Mastodon::RaceConditionError
      end
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
