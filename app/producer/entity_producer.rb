# frozen_string_literal: true
class EntityProducer
  def self.call(payload)
    $redis.zrem("#{payload['account']}:#{payload['entity_type']}", payload['entity_id']) if payload['action'] == 'read'
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'entity')
  end
end
