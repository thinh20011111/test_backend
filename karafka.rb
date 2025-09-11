# frozen_string_literal: true

class KarafkaApp < Karafka::App
  setup do |config|
    config.kafka = {
      'bootstrap.servers': ENV.fetch('KARAFKA_HOST', ''),
      'security.protocol': ENV.fetch('KAFKA_SECURITY_PROTOCOL', 'SASL_PLAINTEXT'),
      'sasl.mechanisms': ENV.fetch('KAFKA_SASL_MECHANISMS', 'PLAIN'),
      'sasl.username': ENV.fetch('KAFKA_SASL_USERNAME', 'test'),
      'sasl.password': ENV.fetch('KAFKA_SASL_PASSWORD', 'test'),
      'acks': 'all', # Bắt buộc mọi replica phải ack trước khi báo thành công
      'enable.idempotence': true,        # Bật chống gửi trùng khi retry
      'retries': 5,                      # Cho phép tự động retry 5 lần nếu lỗi
      'retry.backoff.ms': 100, # Thời gian chờ giữa các lần retry (100ms)
    }
    config.client_id = 'kafka'
    # Recreate consumers with each batch. This will allow Rails code reload to work in the
    # development mode. Otherwise Karafka process would not be aware of code changes
    config.consumer_persistence = !Rails.env.development?
  end

  # Comment out this part if you are not using instrumentation and/or you are not
  # interested in logging events for certain environments. Since instrumentation
  # notifications add extra boilerplate, if you want to achieve max performance,
  # listen to only what you really need for given environment.
  Karafka.monitor.subscribe(
    Karafka::Instrumentation::LoggerListener.new(
      # Karafka, when the logger is set to info, produces logs each time it polls data from an
      # internal messages queue. This can be extensive, so you can turn it off by setting below
      # to false.
      log_polling: false
    )
  )
  # Karafka.monitor.subscribe(Karafka::Instrumentation::ProctitleListener.new)

  # This logger prints the producer development info using the Karafka logger.
  # It is similar to the consumer logger listener but producer oriented.
  Karafka.producer.monitor.subscribe(
    WaterDrop::Instrumentation::LoggerListener.new(
      # Log producer operations using the Karafka logger
      Karafka.logger,
      # If you set this to true, logs will contain each message details
      # Please note, that this can be extensive
      log_messages: false
    )
  )

  # You can subscribe to all consumer related errors and record/track them that way
  #
  # Karafka.monitor.subscribe 'error.occurred' do |event|
  #   type = event[:type]
  #   error = event[:error]
  #   details = (error.backtrace || []).join("\n")
  #   ErrorTracker.send_error(error, type, details)
  # end

  # You can subscribe to all producer related errors and record/track them that way
  # Please note, that producer and consumer have their own notifications pipeline so you need to
  # setup error tracking independently for each of them
  #
  # Karafka.producer.monitor.subscribe('error.occurred') do |event|
  #   type = event[:type]
  #   error = event[:error]
  #   details = (error.backtrace || []).join("\n")
  #   ErrorTracker.send_error(error, type, details)
  # end

  routes.draw do
    # Uncomment this if you use Karafka with ActiveJob
    # You need to define the topic per each queue name you use
    # active_job_topic :default
    # topic :example do
    #   # Uncomment this if you want Karafka to manage your topics configuration
    #   # Managing topics configuration via routing will allow you to ensure config consistency
    #   # across multiple environments
    #   #
    #   # config(partitions: 2, 'cleanup.policy': 'compact')
    #   consumer ExampleConsumer
    # end
    consumer_group ENV.fetch('KAFKA_GROUP_CONSUMER', 'app') do
      topics = JSON.parse(ENV.fetch('KAFKA_TOPIC', '["distribution","watch_history","friend", "notification_insert"]'))
      consumers = {
        'distribution' => DistributionConsumer,
        'watch_history' => WatchHistoryConsumer,
        'friend' => FriendSuggestConsumer,
        'notification_insert' => NotificationInsertConsumer,
        'local_notification' => LocalNotificationConsumer,
        'update_account' => UpdateAccountConsumer,
        'remove_gorse_status' => RemoveGorseStatusConsumer,
      }

      consumers.each do |topic_name, consumer|
        next unless topics.include?(topic_name)
        topic topic_name.to_sym do
          consumer consumer
        end
      end
    end
  end
end

# Karafka now features a Web UI!
# Visit the setup documentation to get started and enhance your experience.
#
# https://karafka.io/docs/Web-UI-Getting-Started
