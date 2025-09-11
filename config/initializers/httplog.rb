
HttpLog.configure do |config|
  config.logger = Rails.logger
  config.enabled = false  # Disable HTTPLog temporarily
  config.compact_log = true
  config.prefix = -> { "[#{Thread.current[:request_id]}]" if Thread.current[:request_id] }
end

# Custom Chewy logging formatter
if Rails.env.production?
  # Avoid redefining the Strategy module - just extend the existing CustomSidekiq class
  if defined?(Chewy::Strategy::CustomSidekiq)
    Chewy::Strategy::CustomSidekiq.class_eval do
      alias_method :original_initialize, :initialize
      
      def initialize
        original_initialize
        log_strategy_info
      end

      private

      def log_strategy_info
        Rails.logger.info({
          request_id: Thread.current[:request_id],
          timestamp: Time.current.iso8601,
          level: 'INFO',
          event: 'chewy_strategy',
          log_type: 'chewy_log',
          chewy_log: {
            strategy: 'custom_sidekiq'
          }
        }.to_json)
      end
    end
  end
end

# Set request ID in thread for httplog correlation
Rails.application.config.middleware.insert_before(
  ActionDispatch::RequestId,
  Class.new do
    def initialize(app)
      @app = app
    end

    def call(env)
      Thread.current[:request_id] = env['action_dispatch.request_id']
      @app.call(env)
    ensure
      Thread.current[:request_id] = nil
    end
  end
)
