# frozen_string_literal: true
class UpdateAccountProducer
  def self.call(payload)
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'update_account')
  end
end
