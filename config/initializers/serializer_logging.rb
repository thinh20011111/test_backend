
# Log missing serializers as structured events
ActiveSupport::Notifications.subscribe('missing_serializer') do |name, start, finish, id, payload|
  Rails.logger.warn({
    request_id: Thread.current[:request_id],
    timestamp: Time.current.iso8601,
    level: 'WARN',
    event: 'missing_serializer',
    log_type: 'application_log',
    application_log: {
      message: 'No serializer found for resource',
      resource: payload[:resource],
      controller: payload[:controller],
      action: payload[:action]
    }
  }.to_json)
end
