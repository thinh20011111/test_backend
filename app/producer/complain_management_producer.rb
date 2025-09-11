# frozen_string_literal: true
class ComplainManagementProducer
  def self.call(payload)
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'complain_management')
  end
end
