# frozen_string_literal: true
class ReportManagementProducer
  def self.call(payload)
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'report_management')
  end
end
