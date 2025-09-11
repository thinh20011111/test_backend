# frozen_string_literal: true

class UpdatePendingRoomWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'pull', retry: 3

  def perform(current_account_id, account_id, token)
    url = URI.parse("#{ENV['END_POINT_CHAT']}/api/v1/rooms.updatePendingRoom")
    payload = { userIds: [current_account_id, account_id] }
    response = HTTP.headers('X-Auth-Token' => token, 'X-User-Id' => current_account_id).post(url, json: payload)
    unless response.code == 200
      Rails.logger.error "Failed to update pending room: #{response.code} - #{response.body}"
      raise "Failed to update pending room: #{response.code} - #{response.body}"
    end
  end
end
