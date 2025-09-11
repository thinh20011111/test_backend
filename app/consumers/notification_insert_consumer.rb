# frozen_string_literal: true

# Example consumer that prints messages payloads
class NotificationInsertConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      payload = message.payload

      status_id = payload['status_id']
      follower_id = payload['follower_id']
      type = payload['type'] || :home
      redistribute = payload['redistribute'] || false
      score = payload['score'] || nil
      NotificationInsertWorker.new.perform(status_id, follower_id, type, score, redistribute)
    end
  rescue StandardError => e
    puts e.message
  end
end
