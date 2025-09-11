# frozen_string_literal: true

# Example consumer that prints messages payloads
class RemoveGorseStatusConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      payload = message.payload

      entity_id = payload['entity_id']
      klass = payload['entity_type'].constantize

      entity = klass.find(entity_id)
      belong = if payload['entity_type'] == 'Account'
                 'user'
               else
                 'page'
               end
      entity.statuses
            .where('created_at > ?', 30.days.ago)
            .where(visibility: :public)
            .in_batches(of: 1000) do |batch|
        batch.each do |status|
          HTTP.headers('X-API-Key' => ENV['GORSE_API_KEY']).delete("#{ENV['GORSE_ENDPOINT']}/api/item/#{status.id}_#{belong}_#{entity_id}")
        end
      end
    end
  rescue StandardError => e
    puts e.message
  end
end
