# frozen_string_literal: true

class Web::PushEmsoNotificationWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'push', retry: 5

  TTL     = 48.hours.to_s
  URGENCY = 'normal'

  def perform(subscription_id, notification_id)
    @subscription = User.find(subscription_id)
    @notification = Notification.find(notification_id)

    # Polymorphically associated activity could have been deleted
    # in the meantime, so we have to double-check before proceeding

    # Đã chặn bên ngoài
    # return unless @notification.activity.present?

    end_point = ENV['NOTIFICATION_API']
    notification_name = ENV['NOTIFICATION_NAME'] || 'on-boarding'
    apikey = ENV.fetch('NOTIFICATION_APIKEY')
    url = "#{end_point}/v1/events/trigger"

    body = {
      name: notification_name,
      to: {
        subscriberId: @subscription.account_id.to_s,
      },
      payload: {},
      overrides: {},
      transactionId: @notification.id.to_s,
    }

    HTTP.headers('Authorization' => "ApiKey #{apikey}").post(url, json: body)
  rescue ActiveRecord::RecordNotFound
    true
  end

  private

  def push_notification_json
    json = I18n.with_locale(@subscription.locale || I18n.default_locale) do
      ActiveModelSerializers::SerializableResource.new(
        @notification,
        serializer: Web::NotificationSerializer,
        scope: @subscription,
        scope_name: :current_push_subscription
      ).as_json
    end

    Oj.dump(json)
  end

  def request_pool
    RequestPool.current
  end
end
