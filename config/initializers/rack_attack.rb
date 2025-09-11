# frozen_string_literal: true

require 'doorkeeper/grape/authorization_decorator'
require 'redis'

class Rack::Attack
  class Request
    def authenticated_token
      return @token if defined?(@token)

      @token = Doorkeeper::OAuth::Token.authenticate(
        Doorkeeper::Grape::AuthorizationDecorator.new(self),
        *Doorkeeper.configuration.access_token_methods
      )
    end

    def remote_ip
      @remote_ip ||= (@env["action_dispatch.remote_ip"] || ip).to_s
    end

    def authenticated_user_id
      authenticated_token&.resource_owner_id
    end

    def unauthenticated?
      !authenticated_user_id
    end

    def api_request?
      path.start_with?('/api')
    end

    def web_request?
      !api_request?
    end

    def paging_request?
      params['page'].present? || params['min_id'].present? || params['max_id'].present? || params['since_id'].present?
    end
  end

  Rack::Attack.safelist('allow from localhost') do |req|
    req.remote_ip == '127.0.0.1' || req.remote_ip == '27.72.30.128' || req.remote_ip== '172.16.1.50' || req.remote_ip == '::1'
  end

  Rack::Attack.blocklist('deny from blocklist') do |req|
    IpBlock.blocked?(req.remote_ip)
  end

  Rack::Attack.blocklist('block_api_comment_mul_status') do |req|
    if (req.post? && req.path == '/api/v1/statuses')
      data_request = JSON.parse(req.body.string)
      user_id = req.authenticated_user_id
      if data_request["in_reply_to_id"].present?
        Rack::Attack::Allow2Ban.filter(user_id, maxretry: 20, findtime: 1.minute, bantime: 10.minute) do
          user_id
        end
      end
    end
  end

  Rack::Attack.blocklist('block_api_comment_one_status') do |req|
    if (req.post? && req.path == '/api/v1/statuses')
      data_request = JSON.parse(req.body.string)
      user_id = req.authenticated_user_id
      if data_request["in_reply_to_id"].present?
        Rack::Attack::Allow2Ban.filter("user_status_#{user_id}_#{data_request["in_reply_to_id"]}", maxretry: 10, findtime: 1.minute, bantime: 10.minute) do
          "user_status_#{user_id}_#{data_request["in_reply_to_id"]}"
        end
      end
    end
  end

  # throttle('throttle_authenticated_api', limit: 600, period: 5.minutes) do |req|
  #   req.authenticated_user_id if req.api_request?
  # end

  # throttle('throttle_unauthenticated_api', limit: 300, period: 5.minutes) do |req|
  #   req.remote_ip if req.api_request? && req.unauthenticated?
  # end

  # throttle('throttle_api_media', limit: 30, period: 30.minutes) do |req|
  #   req.authenticated_user_id if req.post? && req.path.start_with?('/api/v1/media') && req.remote_ip != '27.72.30.128'
  # end

  throttle('throttle_media_proxy', limit: 30, period: 10.minutes) do |req|
    req.remote_ip if req.path.start_with?('/media_proxy')
  end

  throttle('throttle_api_sign_up', limit: 5, period: 30.minutes) do |req|
    req.remote_ip if req.post? && req.path == '/api/v1/accounts'
  end

  throttle('throttle_authenticated_paging', limit: 2700, period: 15.minutes) do |req|
    req.authenticated_user_id if req.paging_request?
  end

  throttle('throttle_unauthenticated_paging', limit: 2700, period: 15.minutes) do |req|
    req.remote_ip if req.paging_request? && req.unauthenticated?
  end

  API_DELETE_REBLOG_REGEX = /\A\/api\/v1\/statuses\/[\d]+\/unreblog/.freeze
  API_DELETE_STATUS_REGEX = /\A\/api\/v1\/statuses\/[\d]+/.freeze

  throttle('throttle_api_delete', limit: 30, period: 30.minutes) do |req|
    req.authenticated_user_id if (req.post? && req.path.match?(API_DELETE_REBLOG_REGEX)) || (req.delete? && req.path.match?(API_DELETE_STATUS_REGEX))
  end

  throttle('throttle_sign_up_attempts/ip', limit: 25, period: 5.minutes) do |req|
    req.remote_ip if req.post? && req.path == '/auth'
  end

  throttle('throttle_password_resets/ip', limit: 25, period: 5.minutes) do |req|
    req.remote_ip if req.post? && req.path == '/auth/password'
  end

  throttle('throttle_password_resets/email', limit: 5, period: 30.minutes) do |req|
    req.params.dig('user', 'email').presence if req.post? && req.path == '/auth/password'
  end

  throttle('throttle_email_confirmations/ip', limit: 25, period: 5.minutes) do |req|
    req.remote_ip if req.post? && %w(/auth/confirmation /api/v1/emails/confirmations).include?(req.path)
  end

  throttle('throttle_email_confirmations/email', limit: 5, period: 30.minutes) do |req|
    if req.post? && req.path == '/auth/password'
      req.params.dig('user', 'email').presence
    elsif req.post? && req.path == '/api/v1/emails/confirmations'
      req.authenticated_user_id
    end
  end

  throttle('throttle_login_attempts/ip', limit: 25, period: 5.minutes) do |req|
    req.remote_ip if req.post? && req.path == '/auth/sign_in'
  end

  throttle('throttle_login_attempts/email', limit: 25, period: 1.hour) do |req|
    req.session[:attempt_user_id] || req.params.dig('user', 'email').presence if req.post? && req.path == '/auth/sign_in'
  end

  throttle('api/ip', limit: 60, period: 1.minute) do |req|
    if req.path.start_with?('/api') && (req.post? || req.patch? || req.delete?)
      req.remote_ip
    end
  end

  self.blocklisted_responder = lambda do |data|
    env = data.instance_variable_get(:@env)
    if env['rack.attack.matched'] == "block_api_comment_one_status"
      key = "#{data.authenticated_user_id}:spam_comment_one_status"
      redis = Redis.new
      check_time = redis.get(key)
      if check_time.nil?
        time = Time.now + 10.minute
        redis.set(key, time.to_s)
        redis.expire(key, 600)
        check_time = redis.get(key)
      end
      [ 429, {}, [{ error: I18n.t('errors.429'), type_error: 'comment', time_ban: check_time }.to_json]]
    elsif env['rack.attack.matched'] == "block_api_comment_mul_status"
      [ 429, {}, [{ error: I18n.t('errors.429') }.to_json]]
    else
      [ 429, {}, [{ error: I18n.t('errors.429') }.to_json]]
    end
  end
  
  self.throttled_responder = lambda do |env|
    now        = Time.now.utc
    match_data = env['rack.attack.match_data']  || { limit: 0, period: 60 }

    headers = {
      'Content-Type'          => 'application/json',
      'X-RateLimit-Limit'     => match_data[:limit].to_s,
      'X-RateLimit-Remaining' => '0',
      'X-RateLimit-Reset'     => (now + (match_data[:period] - now.to_i % match_data[:period])).iso8601(6),
    }

    [429, headers, [{ error: I18n.t('errors.429') }.to_json]]
  end
end
