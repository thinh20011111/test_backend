# frozen_string_literal: true
require 'redi_search'

RediSearch.configure do |config|
  config.redis_config = {
    host: ENV.fetch('REDISEARCH_HOST', 'localhost'),
    port: ENV.fetch('REDISEARCH_PORT', '6380')
  }
end

if ENV.fetch('SENTINEL_HOST_1', false)
  sentinels = [
  { host: ENV.fetch('SENTINEL_HOST_1', 'sentinel1'), port: ENV.fetch('SENTINEL_PORT', '26379').to_i },
  { host: ENV.fetch('SENTINEL_HOST_2', 'sentinel2'), port: ENV.fetch('SENTINEL_PORT', '26379').to_i },
  { host: ENV.fetch('SENTINEL_HOST_3', 'sentinel3'), port: ENV.fetch('SENTINEL_PORT', '26379').to_i }
]

$redisearch = Redis.new(
  url: "redis://:#{ENV.fetch('REDISEARCH_PASSWORD', '')}@#{ENV.fetch('REDISEARCH_MASTER_NAME', 'mymaster')}",
  sentinels: sentinels,
  role: :master # Hoặc :slave nếu bạn muốn đọc từ slave
)
else
  $redisearch = Redis.new(
  url: "redis://:#{ENV.fetch('REDISEARCH_PASSWORD', '')}@#{ENV.fetch('REDISEARCH_HOST', 'localhost')}:#{ENV.fetch('REDISEARCH_PORT', '6380')}"
)

end
