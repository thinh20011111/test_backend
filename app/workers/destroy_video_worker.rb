# frozen_string_literal: true

class DestroyVideoWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  END_POINT_PT = ENV['END_POINT_PT']
  CLIENT_ID_PT = ENV['CLIENT_ID_PT']
  CLIENT_SECRET_PT = ENV['CLIENT_SECRET_PT']
  USERNAME_PT = ENV['USERNAME_PT']
  PASSWORD_PT = ENV['PASSWORD_PT']

  def perform(video_id)
    url = "#{ENV['END_POINT_PT']}/api/v1/videos/#{video_id}"
    token = oauth_pt['access_token']
    response = HTTP.headers('Authorization' => 'Bearer ' + token.to_s).delete(url)
    unless response.status.success?
      raise response.body
    end
  end

  def oauth_pt
    cache_key = 'response_token_pt'
    cached_response = Rails.cache.read(cache_key)
    if cached_response.nil?
      url = "#{END_POINT_PT}/api/v1/users/token"
      payload = {
        client_id: CLIENT_ID_PT,
        client_secret: CLIENT_SECRET_PT,
        response_type: 'code',
        grant_type: 'password',
        scope: 'upload',
        username: USERNAME_PT,
        password: PASSWORD_PT,
      }
      response = HTTP.headers('Content-Type' => 'application/x-www-form-urlencoded', 'Accept' => 'application/json').post(url, form: payload)

      Rails.cache.write(cache_key, response.parse, expires_in: 8.hours)
      response.parse
    else
      cached_response
    end
  end
end
