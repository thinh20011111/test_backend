
# Security events logging for ELK
if Rails.env.production?
  # Log authentication failures
  ActiveSupport::Notifications.subscribe('warden.authentication') do |name, start, finish, id, payload|
    if payload[:result] == :failure
      Rails.logger.warn({
        event: 'authentication_failure',
        strategy: payload[:strategy],
        scope: payload[:scope],
        ip_address: payload[:request]&.ip,
        user_agent: payload[:request]&.user_agent,
        timestamp: Time.current.iso8601
      }.to_json)
    end
  end

  # Log suspicious activity
  ActiveSupport::Notifications.subscribe('suspicious_activity') do |*args|
    event = ActiveSupport::Notifications::Event.new(*args)
    
    Rails.logger.warn({
      event: 'suspicious_activity',
      activity_type: event.payload[:type],
      details: event.payload[:details],
      ip_address: event.payload[:ip],
      user_id: event.payload[:user_id],
      timestamp: Time.current.iso8601
    }.to_json)
  end
end
