# frozen_string_literal: true
class RemoveGorseStatusProducer
  def self.call(payload)
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'remove_gorse_status')
  end
end
