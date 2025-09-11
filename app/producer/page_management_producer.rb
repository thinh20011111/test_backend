# frozen_string_literal: true
class PageManagementProducer
  def self.call(payload)
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'page_management')
  end
end
