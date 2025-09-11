# frozen_string_literal: true

# Example consumer that prints messages payloads
class WatchHistoryConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      payload = message.payload
      account_id = payload['account_id']
      insert_data = payload['statuses'].map do |item|
        { account_id: account_id, status_id: item['id'], action_type: payload['action_type'] }
      end
      inserted_records = WatchHistory.upsert_all(insert_data, unique_by: [:account_id, :status_id, :action_type])
      next if inserted_records.blank?
      payload['statuses'].each do |item|
        StatusStat.find_by(status_id: item['id'])&.increment!('impressions')
      end
    end
  end

  # Run anything upon partition being revoked
  # def revoked
  # end

  # Define here any teardown things you want when Karafka server stops
  # def shutdown
  # end
end
