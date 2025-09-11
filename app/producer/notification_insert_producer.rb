# frozen_string_literal: true
class NotificationInsertProducer
  def self.call(payload)
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'notification_insert')
  end
end
