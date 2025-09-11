# frozen_string_literal: true
class GroupManagementProducer
  def self.call(payload)
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'groups_management')
  end
end
