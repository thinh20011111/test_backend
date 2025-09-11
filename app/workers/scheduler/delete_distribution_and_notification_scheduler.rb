# frozen_string_literal: true

class Scheduler::DeleteDistributionAndNotificationScheduler
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  include Redisable
  sidekiq_options retry: 0

  def perform
    Distribution.where('created_at < ?', 15.days.ago).select(:id, :entity_id, :key).find_in_batches(batch_size: 5000) do |distributions|
      result = distributions.each_with_object(Hash.new { |h, k| h[k] = [] }) do |distribution, hash|
        hash[distribution.key] << distribution.entity_id
      end
      result.each do |key, value|
        redis.zrem(key, value)
      end
    end
    Distribution.where('created_at < ?', 15.days.ago).delete_all
    Notification.where('created_at < ?', 15.days.ago).delete_all
  end
end
