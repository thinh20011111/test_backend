# frozen_string_literal: true

class RemovalProjectDistributionWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(project_id)
    timeline_key = 'suggestion:project'
    $redis.zrem(timeline_key, project_id)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
