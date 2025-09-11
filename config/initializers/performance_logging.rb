# API Request start logging for ELK
if Rails.env.production?
  ActiveSupport::Notifications.subscribe('start_processing.action_controller') do |*args|
    event = ActiveSupport::Notifications::Event.new(*args)

    Rails.logger.info({
      request_id: Thread.current[:request_id],
      timestamp: Time.current.iso8601,
      level: 'INFO',
      event: 'api_request_start',
      log_type: 'api_request',
      api_request: {
        method: event.payload[:method],
        path: event.payload[:path],
        controller: event.payload[:controller],
        action: event.payload[:action],
        params: event.payload[:params]&.except(:controller, :action),
        user_id: nil, # Will be filled by custom_payload
        user_agent: event.payload[:headers]&.[]('HTTP_USER_AGENT'),
        remote_ip: event.payload[:headers]&.[]('HTTP_X_FORWARDED_FOR')
      }
    }.to_json)
  end
end