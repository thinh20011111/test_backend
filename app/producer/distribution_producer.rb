# frozen_string_literal: true
class DistributionProducer
  def self.call(payload)
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'distribution')
  end
end
