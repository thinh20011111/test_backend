# frozen_string_literal: true

class Web::CancelEmsoNotificationWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'push', retry: 5

  TTL     = 48.hours.to_s
  URGENCY = 'normal'

  def perform(notification_id)
    end_point = ENV['NOTIFICATION_API']
    apikey = ENV.fetch('NOTIFICATION_APIKEY')
    url = "#{end_point}/v1/events/trigger/#{notification_id}"

    HTTP.headers('Authorization' => "ApiKey #{apikey}").delete(url)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
