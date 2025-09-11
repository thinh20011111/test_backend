# frozen_string_literal: true

class RemoveCacheFeedWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(type, user_id, exclude = nil)
    cursor, keys = $redisearch.scan(0, match: "#{type}.#{user_id}.*", count: 100)
    keys -= ["#{type}.#{user_id}.#{exclude}"] if exclude.present?
    $redisearch.del(*keys) unless keys.empty?
  end
end
