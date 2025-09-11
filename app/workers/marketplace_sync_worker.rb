# frozen_string_literal: true

class MarketplaceSyncWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  sidekiq_options queue: 'marketplace_sync'

  TOKEN = ENV['TOKEN_MARKETPLACE']
  END_POINT = ENV['END_POINT_MARKETPLACE']

  def perform(method_name, json_payload, access_token)
    if END_POINT && TOKEN && access_token
      payload = JSON.parse(json_payload)

      response = case method_name
                 when 'sync_user_marketplace'
                   sync_user_markeplace(payload)
                 when 'sync_page_marketplace'
                   sync_page_markeplace(payload, access_token)
                 when 'sync_block_user_marketplace'
                   sync_block_user_marketplace(payload, access_token)
                 when 'sync_unblock_user_marketplace'
                   sync_unblock_user_marketplace(payload, access_token)
                 when 'sync_all_block_user_marketplace'
                   sync_all_block_user_marketplace(payload)
                 else
                   # Xử lý logic mặc định khi tên phương thức không hợp lệ
                 end

      unless response.status.success?
        raise response.body
      end
    end
  end

  def sync_user_markeplace(payload)
    url = "#{END_POINT}/api/v1/registrations"
    HTTP.headers('Authorization' => 'Bearer ' + TOKEN).post(url, json: payload)
  end

  def sync_page_markeplace(payload, access_token)
    url = "#{END_POINT}/api/v1/pages"
    HTTP.headers('Authorization' => 'Bearer ' + access_token).post(url, json: payload)
  end

  def sync_block_user_marketplace(payload, access_token)
    url = "#{END_POINT}/api/v1/blocks"
    HTTP.headers('Authorization' => 'Bearer ' + access_token).post(url, json: payload)
  end

  def sync_unblock_user_marketplace(payload, access_token)
    block_id = payload['account_id']
    url = "#{END_POINT}/api/v1/blocks/#{block_id}"
    HTTP.headers('Authorization' => 'Bearer ' + access_token).delete(url)
  end

  def sync_all_block_user_marketplace(payload)
    url = "#{END_POINT}/api/v1/sync_all_block_user"
    HTTP.headers('Authorization' => 'Bearer ' + TOKEN).post(url, json: payload)
  end
end
