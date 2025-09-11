# frozen_string_literal: true

if ENV['REDIS_CLUSTER_NODES']
  redis_connection = Redis.new(
  cluster: ENV['REDIS_CLUSTER_NODES'] ? JSON.parse(ENV['REDIS_CLUSTER_NODES']): [],
  password: ENV['REDIS_PASSWORD'],
  )
else
  redis_connection = Redis.new(
  url: ENV['REDIS_URL'],
  driver: :hiredis
  )
end


namespace = ENV.fetch('REDIS_NAMESPACE') { nil }

if namespace
  $redis = Redis::Namespace.new(namespace, redis: redis_connection)
else
  $redis = redis_connection
end
