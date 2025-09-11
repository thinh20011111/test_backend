# frozen_string_literal: true

class Web::ReadNotificationWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'push', retry: 5

  TTL     = 48.hours.to_s
  URGENCY = 'normal'

  def perform(account_id, notification_id)
    end_point = ENV['NOTIFICATION_API']
    apikey = ENV.fetch('NOTIFICATION_APIKEY')
    url = "#{end_point}/v1/subscribers/#{account_id}/transaction/#{notification_id}/seen"
    HTTP.headers('Authorization' => "ApiKey #{apikey}").post(url)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
