
class Api::BaseController < ApplicationController
  before_action :log_api_request
  after_action :log_api_response

  private

  def log_api_request
    Rails.logger.info({
      event: 'api_request_start',
      controller: controller_name,
      action: action_name,
      method: request.method,
      path: request.path,
      params: filtered_params,
      user_id: current_user&.id,
      user_agent: request.user_agent,
      remote_ip: request.remote_ip,
      timestamp: Time.current.iso8601
    }.to_json)
  end

  def log_api_response
    Rails.logger.info({
      event: 'api_request_complete',
      controller: controller_name,
      action: action_name,
      status: response.status,
      duration: request.env['REQUEST_START_TIME'] ? (Time.current.to_f - request.env['REQUEST_START_TIME'].to_f) * 1000 : nil,
      user_id: current_user&.id,
      timestamp: Time.current.iso8601
    }.to_json)
  end

  def filtered_params
    params.except(:controller, :action, :format).to_unsafe_h
  end
end

# frozen_string_literal: true

class Api::BaseController < ApplicationController
  DEFAULT_STATUSES_LIMIT = 10
  DEFAULT_ACCOUNTS_LIMIT = 40
  DEFAULT_COMMENTS_LIMIT = 10
  DEFAULT_EVENT_LIMIT = 5

  include RateLimitHeaders
  include Authorization

  skip_before_action :store_current_location
  skip_before_action :require_functional!, unless: :whitelist_mode?

  before_action :require_authenticated_user!, if: :disallow_unauthenticated_api_access?
  before_action :set_cache_headers

  protect_from_forgery with: :null_session

  skip_around_action :set_locale

  rescue_from ActiveRecord::RecordInvalid, Mastodon::ValidationError do |e|
    render json: { error: e.to_s }, status: 422
  end

  rescue_from ActiveRecord::RecordNotUnique do
    render json: { error: 'Duplicate record' }, status: 422
  end

  rescue_from ActiveRecord::RecordNotFound do
    render json: { error: 'Record not found' }, status: 404
  end

  rescue_from HTTP::Error, Mastodon::UnexpectedResponseError do
    render json: { error: 'Remote data could not be fetched' }, status: 503
  end

  rescue_from OpenSSL::SSL::SSLError do
    render json: { error: 'Remote SSL certificate could not be verified' }, status: 503
  end

  rescue_from Mastodon::NotPermittedError do
    render json: { error: 'This action is not allowed' }, status: 403
  end

  rescue_from Seahorse::Client::NetworkingError do |e|
    Rails.logger.warn "Storage server error: #{e}"
    render json: { error: 'There was a temporary problem serving your request, please try again' }, status: 503
  end

  rescue_from Mastodon::RaceConditionError, Stoplight::Error::RedLight do
    render json: { error: 'There was a temporary problem serving your request, please try again' }, status: 503
  end

  rescue_from Mastodon::RateLimitExceededError do
    render json: { error: I18n.t('errors.429') }, status: 429
  end

  rescue_from ActionController::ParameterMissing do |e|
    render json: { error: e.to_s }, status: 400
  end

  def doorkeeper_unauthorized_render_options(error: nil)
    { json: { error: (error.try(:description) || 'Not authorized') } }
  end

  def doorkeeper_forbidden_render_options(*)
    { json: { error: 'This action is outside the authorized scopes' } }
  end

  protected

  def set_pagination_headers(next_path = nil, prev_path = nil)
    links = []
    links << [next_path, [%w(rel next)]] if next_path
    links << [prev_path, [%w(rel prev)]] if prev_path
    response.headers['Link'] = LinkHeader.new(links) unless links.empty?
  end

  def limit_param(default_limit)
    return default_limit unless params[:limit]

    [params[:limit].to_i.abs, default_limit * 20].min
  end

  def params_slice(*keys)
    params.slice(*keys).permit(*keys)
  end

  def current_resource_owner
    @current_user ||= Rails.cache.fetch("user-#{doorkeeper_token.resource_owner_id}", expires_in: 1.day) { User.find(doorkeeper_token.resource_owner_id) } if doorkeeper_token
   
    # pattern = /^Bearer /
    # header  = request.headers['Authorization']
    # header.gsub(pattern, '') if header && header.match(pattern)

    # @current_user ||= User.find(6)
  end

  def current_user
    current_resource_owner || super
  rescue ActiveRecord::RecordNotFound
    nil
  end

  def require_authenticated_user!
    render json: { error: 'This method requires an authenticated user' }, status: 401 unless current_user
  end

  def require_user!
    if !current_user
      render json: { error: 'This method requires an authenticated user' }, status: 422
    elsif !current_user.confirmed?
      render json: { error: 'Your login is missing a confirmed e-mail address', type: 'confirmed' }, status: 403
    elsif !current_user.approved?
      render json: { error: 'Your login is currently pending approval' }, status: 403
    elsif current_account.suspended?
      render json: { error: 'Tài khoản của bạn đã bị tạm ngừng' }, status: 403
    # elsif !current_user.functional?
    #   render json: { error: 'Your login is currently disabled', type: 'suspended' }, status: 403
    else
      # update_user_sign_in
    end
  end

  def validate_user!
    if !current_user
      render json: { error: 'This method requires an authenticated user' }, status: 422
    else
      # update_user_sign_in
    end
  end

  def check_staff!
    authorize current_account, :index?
  end

  def render_empty
    render json: {}, status: 200
  end

  def render_empty_success(message = nil)
    render json: { success: true, error: false, message: message }, status: 200
  end

  def authorize_if_got_token!(*scopes)
    doorkeeper_authorize!(*scopes) if doorkeeper_token
  end

  def set_cache_headers
    response.headers['Cache-Control'] = 'no-cache, no-store, max-age=0, must-revalidate'
  end

  def disallow_unauthenticated_api_access?
    authorized_fetch_mode?
  end
end
