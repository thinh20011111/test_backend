# frozen_string_literal: true
class LocalNotificationProducer
  def self.call(payload)
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'local_notification')
  end
end
