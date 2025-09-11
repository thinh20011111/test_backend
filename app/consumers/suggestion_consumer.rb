# frozen_string_literal: true

# Example consumer that prints messages payloads
class SuggestionConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      payload = message.payload

      entity_id = payload['entity_id']
      follower_id = payload['follower_id']
      type = payload['type']
      skip_filter = payload['skip_filter'] || false
      created_at = payload['created_at'] || nil

      SuggestWorker.new.perform(entity_id, follower_id, type, skip_filter, created_at)
    end
  rescue StandardError => e
    puts e.message
  end
end
