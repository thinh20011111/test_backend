
if Rails.env.production?
  ActiveSupport::Notifications.subscribe('sql.active_record') do |*args|
    event = ActiveSupport::Notifications::Event.new(*args)
    
    # Skip internal Rails queries
    unless event.payload[:name]&.include?('SCHEMA') || event.payload[:sql]&.include?('SHOW ')
      Rails.logger.info({
        event: 'database_query',
        sql: event.payload[:sql],
        duration: event.duration.round(2),
        name: event.payload[:name],
        timestamp: Time.current.iso8601
      }.to_json)
    end
  end
end
