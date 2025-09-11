# frozen_string_literal: true
class RealUserProducer
  def self.call(payload)
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'real_users')
  end
end
