# frozen_string_literal: true

# Example consumer that prints messages payloads
class LocalNotificationConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      payload = message.payload

      receiver_account_id = payload['receiver_account_id']
      activity_id = payload['activity_id'] || nil
      activity_class_name = payload['activity_class_name'] || nil
      type = payload['type'].to_s || nil
      from_account_id = payload['from_account_id'] || nil
      page_owner_id = payload['page_owner_id'] || nil
      data_template = payload['data_template'] || nil

      LocalNotificationWorker.new.perform(receiver_account_id, activity_id, activity_class_name, type, from_account_id, page_owner_id, data_template)
    end
  rescue StandardError => e
    puts e.message
  end
end
