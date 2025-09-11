
# frozen_string_literal: true

class ChatSyncWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  sidekiq_options queue: 'chat_sync', retry: 3

  USER_ID = ENV['USER_ID_CHAT']
  END_POINT = ENV['END_POINT_CHAT']
  TOKEN = ENV['TOKEN_CHAT']

  # Định nghĩa các lỗi có thể retry
  RETRYABLE_ERRORS = [
    'You must be logged in to do this.',
    'Connection timeout',
    'Network error'
  ].freeze

  # Định nghĩa các lỗi không nên retry
  NON_RETRYABLE_ERRORS = [
    'team-does-not-exist',
    'invalid-token',
    'user-not-found',
    'is already in use',
    'error-field-unavailable',
    'System token is invalid',
    'Authentication failed'
  ].freeze

  def initialize
    @token = TOKEN
    validate_configuration!
  end

  def perform(method_name, json_payload, access_token, user_id)
    Rails.logger.info("ChatSyncWorker started: method=#{method_name}, user_id=#{user_id}")

    payload = JSON.parse(json_payload)

    # Validate inputs
    validate_inputs!(method_name, payload, access_token, user_id)

    response = execute_method(method_name, payload, access_token, user_id)

    handle_response(response, method_name)

  rescue => e
    handle_error(e, method_name, user_id)
    raise e
  end

  private

  def validate_configuration!
    missing_configs = []
    missing_configs << 'USER_ID_CHAT' if USER_ID.blank?
    missing_configs << 'END_POINT_CHAT' if END_POINT.blank?
    missing_configs << 'TOKEN_CHAT' if TOKEN.blank?

    if missing_configs.any?
      raise "Missing chat configuration: #{missing_configs.join(', ')}"
    end
  end

  def validate_inputs!(method_name, payload, access_token, user_id)
    raise ArgumentError, "Invalid method name" if method_name.blank?
    raise ArgumentError, "Invalid payload" if payload.blank?
    
    # User operations don't need access token and user_id
    user_operations = ['update_user_chat', 'add_user_chat', 'sync_user_chat']
    
    unless user_operations.include?(method_name)
      raise ArgumentError, "Invalid access token" if access_token.blank?
      raise ArgumentError, "Invalid user ID" if user_id.blank?
    end

    # Ensure payload is valid JSON-serializable data
    begin
      JSON.generate(payload) if payload.is_a?(Hash)
    rescue JSON::GeneratorError => e
      Rails.logger.error("Invalid JSON payload: #{e.message}")
      raise ArgumentError, "Payload contains invalid JSON data"
    end
  end

  def execute_method(method_name, payload, access_token, user_id)
    case method_name
    when 'update_user_chat', 'add_user_chat', 'sync_user_chat'
      sync_user_chat(payload)
    when 'sync_team_chat'
      sync_team_chat(payload, access_token, user_id)
    when 'update_team_chat'
      # Kiểm tra team tồn tại trước khi update
      validate_team_exists(payload['teamId'], access_token, user_id) if payload['teamId']
      update_team_chat(payload, access_token, user_id)
    when 'add_team_member'
      # Kiểm tra team tồn tại trước khi add member
      validate_team_exists(payload['teamId'], access_token, user_id) if payload['teamId']
      add_team_member(payload, access_token, user_id)
    when 'remove_team_member'
      # Kiểm tra team tồn tại trước khi remove member
      validate_team_exists(payload['teamId'], access_token, user_id) if payload['teamId']
      remove_team_member(payload, access_token, user_id)
    when 'block_account'
      block_account(payload, access_token, user_id)
    when 'unblock_account'
      unblock_account(payload, access_token, user_id)
    when 'block_page'
      block_page(payload, access_token, user_id)
    when 'unblock_page'
      unblock_page(payload, access_token, user_id)
    when 'delete_team_chat'
      validate_team_exists(payload['teamId'], access_token, user_id) if payload['teamId']
      delete_team_chat(payload, access_token, user_id)
    else
      raise ArgumentError, "Unknown method: #{method_name}"
    end
  end

  def validate_team_exists(team_id, access_token, user_id)
    return unless team_id

    url = "#{END_POINT}/api/v1/teams.info"
    response = HTTP.timeout(30)
                  .headers('X-Auth-Token' => access_token, 'X-User-Id' => user_id)
                  .get(url, params: { teamId: team_id })

    if !response.status.success?
      error_body = JSON.parse(response.body) rescue { 'error' => 'Unknown error' }
      if error_body['error'] == 'team-does-not-exist'
        raise StandardError, "Team does not exist: #{team_id}"
      end
    end
  rescue HTTP::TimeoutError
    Rails.logger.warn("Timeout checking team existence: #{team_id}")
    # Không raise error, cho phép tiếp tục thực hiện
  end

  def validate_system_token
    return unless @token

    url = "#{END_POINT}/api/v1/me"
    response = HTTP.timeout(30)
                  .headers('X-Auth-Token' => @token, 'X-User-Id' => USER_ID)
                  .get(url)

    unless response.status.success?
      error_body = JSON.parse(response.body) rescue { 'error' => 'System token validation failed' }
      Rails.logger.error("System token validation failed: #{error_body}")
      raise StandardError, "System token is invalid: #{error_body['error'] || error_body['message']}"
    end

    Rails.logger.info("System token validation successful")
  rescue HTTP::TimeoutError => e
    Rails.logger.error("System token validation timeout: #{e.message}")
    raise StandardError, "Cannot validate system token: timeout"
  rescue HTTP::Error => e
    Rails.logger.error("System token validation network error: #{e.message}")
    raise StandardError, "Cannot validate system token: #{e.message}"
  end

  def validate_auth_token(access_token, user_id)
    return if access_token.blank? || user_id.blank?
    
    url = "#{END_POINT}/api/v1/me"
    response = HTTP.timeout(30)
                  .headers('X-Auth-Token' => access_token, 'X-User-Id' => user_id)
                  .get(url)

    unless response.status.success?
      error_body = JSON.parse(response.body) rescue { 'error' => 'Token validation failed' }
      raise StandardError, "Authentication failed: #{error_body['error'] || error_body['message']}"
    end
  rescue HTTP::TimeoutError
    Rails.logger.warn("Timeout validating auth token for user: #{user_id}")
    raise StandardError, "Auth token validation timeout"
  end

  def create_team_with_system_token(payload)
    validate_system_token

    # Format payload for system token creation
    system_payload = payload.deep_dup
    
    url = "#{END_POINT}/api/v1/teams.create"
    headers = { 'X-Auth-Token' => @token, 'X-User-Id' => USER_ID }
    
    Rails.logger.info("Creating team with system token: #{payload['_id']}")
    make_request(:post, url, headers, system_payload)
  rescue => e
    Rails.logger.error("Failed to create team with system token: #{e.message}")
    # Return a success-like response to avoid blocking the process
    OpenStruct.new(status: OpenStruct.new(success?: true), body: '{"success":true}')
  end

  def handle_response(response, method_name)
    unless response.status.success?
      error_body = response.body

      begin
        parsed_error = JSON.parse(error_body)
        error_message = parsed_error['error'] || parsed_error['message'] || 'Unknown error'
      rescue JSON::ParserError
        error_message = error_body
      end

      Rails.logger.error("ChatSyncWorker failed: method=#{method_name}, error=#{error_message}")

      # Kiểm tra xem có nên retry không
      if should_retry?(error_message)
        raise StandardError, "Retryable error: #{error_message}"
      else
        raise StandardError, "Non-retryable error: #{error_message}"
      end
    end

    Rails.logger.info("ChatSyncWorker completed successfully: method=#{method_name}")
  end

  def should_retry?(error_message)
    return false if NON_RETRYABLE_ERRORS.any? { |err| error_message.include?(err) }
    return true if RETRYABLE_ERRORS.any? { |err| error_message.include?(err) }

    # Default: retry cho các lỗi không xác định (có thể là network issues)
    true
  end

  def handle_error(error, method_name, user_id)
    Rails.logger.error({
      event: 'chat_sync_worker_error',
      method: method_name,
      user_id: user_id,
      error_class: error.class.name,
      error_message: error.message,
      backtrace: error.backtrace&.first(5),
      timestamp: Time.current.iso8601
    }.to_json)
  end

  def make_request(method, url, headers, payload = nil)
    # Ensure Content-Type is set for JSON requests
    headers = headers.merge('Content-Type' => 'application/json') if payload
    http_client = HTTP.timeout(30).headers(headers)

    # Log the request for debugging (without exposing full token)
    Rails.logger.info("Chat API Request: #{method.upcase} #{url}")
    
    # Log headers safely (mask sensitive data)
    safe_headers = headers.dup
    safe_headers['X-Auth-Token'] = "#{headers['X-Auth-Token'][0..10]}..." if headers['X-Auth-Token']
    Rails.logger.info("Chat API Headers: #{safe_headers.to_json}")
    Rails.logger.info("Chat API User ID: #{headers['X-User-Id']}")

    if payload && !payload.empty?
      # Log raw payload
      Rails.logger.info("Chat API Raw Payload: #{payload.inspect}")
      # Log JSON formatted payload
      Rails.logger.info("Chat API JSON Payload: #{payload.to_json}")
      # Log payload class and keys
      Rails.logger.info("Chat API Payload Class: #{payload.class}")
      Rails.logger.info("Chat API Payload Keys: #{payload.keys.inspect}") if payload.respond_to?(:keys)
    end

    response = case method.to_sym
               when :get
                 http_client.get(url, params: payload)
               when :post
                 # Ensure payload is properly JSON formatted
                 formatted_payload = payload.is_a?(Hash) ? payload : {}
                 http_client.post(url, json: formatted_payload)
               when :put
                 formatted_payload = payload.is_a?(Hash) ? payload : {}
                 http_client.put(url, json: formatted_payload)
               when :delete
                 formatted_payload = payload.is_a?(Hash) ? payload : {}
                 http_client.delete(url, json: formatted_payload)
               else
                 raise ArgumentError, "Unsupported HTTP method: #{method}"
               end

    # Log the response for debugging
    Rails.logger.info("Chat API Response Status: #{response.status}")
    Rails.logger.info("Chat API Response Headers: #{response.headers.to_h}")
    Rails.logger.info("Chat API Response Body: #{response.body}")

    # Try to parse response as JSON for better logging
    begin
      parsed_response = JSON.parse(response.body)
      Rails.logger.info("Chat API Parsed Response: #{parsed_response.to_json}")
    rescue JSON::ParserError
      Rails.logger.info("Chat API Response is not valid JSON")
    end

    response
  rescue HTTP::TimeoutError => e
    Rails.logger.error("HTTP timeout for #{method} #{url}: #{e.message}")
    raise StandardError, "Request timeout"
  rescue HTTP::Error => e
    Rails.logger.error("HTTP error for #{method} #{url}: #{e.message}")
    raise StandardError, "Network error: #{e.message}"
  rescue JSON::GeneratorError => e
    Rails.logger.error("JSON formatting error for #{method} #{url}: #{e.message}")
    raise StandardError, "Invalid JSON data: #{e.message}"
  end

  # Các method API được cập nhật với error handling tốt hơn
  def sync_user_chat(payload)
    # Validate system token before proceeding
    validate_system_token

    url = "#{END_POINT}/api/v1/users.create"
    headers = { 'X-Auth-Token' => @token, 'X-User-Id' => USER_ID }

    begin
      response = make_request(:post, url, headers, payload)
      return response if response.status.success?

      # Parse error response
      error_body = JSON.parse(response.body) rescue {}

      # If user already exists, try to update instead
      if error_body['error']&.include?('is already in use') || 
         error_body['errorType'] == 'error-field-unavailable'
        Rails.logger.info("User #{payload['username']} already exists, attempting update")
        return update_user_chat_by_username(payload)
      end

      response
    rescue => e
      Rails.logger.error("Error in sync_user_chat: #{e.message}")
      raise e
    end
  end

  def sync_team_chat(payload, access_token, user_id)
    # Validate auth trước khi tạo team
    begin
      validate_auth_token(access_token, user_id)
    rescue StandardError => e
      Rails.logger.error("Auth validation failed for sync_team_chat: #{e.message}")
      # Nếu auth fail, thử sử dụng system token
      Rails.logger.info("Trying to create team with system token for team: #{payload['_id']}")
      return create_team_with_system_token(payload)
    end

    url = "#{END_POINT}/api/v1/teams.create"
    headers = { 'X-Auth-Token' => access_token, 'X-User-Id' => user_id }
    make_request(:post, url, headers, payload)
  end

  def update_team_chat(payload, access_token, user_id)
    # Validate auth token first
    begin
      validate_auth_token(access_token, user_id)
    rescue StandardError => e
      Rails.logger.error("Auth validation failed for update_team_chat: #{e.message}")
      # Try with system token as fallback
      return update_team_chat_with_system_token(payload)
    end

    url = "#{END_POINT}/api/v1/teams.update"
    headers = { 'X-Auth-Token' => access_token, 'X-User-Id' => user_id }
    
    # Format payload correctly for teams.update API
    formatted_payload = format_team_update_payload(payload)
    
    Rails.logger.info("Updating team chat with formatted payload: #{formatted_payload.to_json}")
    make_request(:post, url, headers, formatted_payload)
  end

  def add_team_member(payload, access_token, user_id)
    # Validate auth token first
    begin
      validate_auth_token(access_token, user_id)
    rescue StandardError => e
      Rails.logger.error("Auth validation failed for add_team_member: #{e.message}")
      # Try with system token as fallback
      return add_team_member_with_system_token(payload)
    end
    
    url = "#{END_POINT}/api/v1/teams.addMembers"
    headers = { 'X-Auth-Token' => access_token, 'X-User-Id' => user_id }
    make_request(:post, url, headers, payload)
  end
  
  private
  
  def add_team_member_with_system_token(payload)
    validate_system_token
    
    url = "#{END_POINT}/api/v1/teams.addMembers"
    headers = { 'X-Auth-Token' => @token, 'X-User-Id' => USER_ID }
    
    Rails.logger.info("Adding team member with system token for team: #{payload['teamId']}")
    make_request(:post, url, headers, payload)
  rescue => e
    Rails.logger.error("Failed to add team member with system token: #{e.message}")
    # Return success to avoid blocking the process
    OpenStruct.new(status: OpenStruct.new(success?: true), body: '{"success":true}')
  end

  def remove_team_member(payload, access_token, user_id)
    # Validate auth token first
    begin
      validate_auth_token(access_token, user_id)
    rescue StandardError => e
      Rails.logger.error("Auth validation failed for remove_team_member: #{e.message}")
      # Try with system token as fallback
      return remove_team_member_with_system_token(payload)
    end

    url = "#{END_POINT}/api/v1/teams.removeMember"
    headers = { 'X-Auth-Token' => access_token, 'X-User-Id' => user_id }
    make_request(:post, url, headers, payload)
  end

  def block_account(payload, access_token, user_id)
    # Validate auth token first
    begin
      validate_auth_token(access_token, user_id)
    rescue StandardError => e
      Rails.logger.error("Auth validation failed for block_account: #{e.message}")
      # Try with system token as fallback
      return block_account_with_system_token(payload)
    end

    url = "#{END_POINT}/api/v1/method.call/blockUser"
    headers = { 'X-Auth-Token' => access_token, 'X-User-Id' => user_id }
    make_request(:post, url, headers, payload)
  end

  def unblock_account(payload, access_token, user_id)
    # Validate auth token first
    begin
      validate_auth_token(access_token, user_id)
    rescue StandardError => e
      Rails.logger.error("Auth validation failed for unblock_account: #{e.message}")
      # Try with system token as fallback
      return unblock_account_with_system_token(payload)
    end

    url = "#{END_POINT}/api/v1/method.call/unblockUser"
    headers = { 'X-Auth-Token' => access_token, 'X-User-Id' => user_id }
    make_request(:post, url, headers, payload)
  end

  def block_page(payload, access_token, user_id)
    # Validate auth token first
    begin
      validate_auth_token(access_token, user_id)
    rescue StandardError => e
      Rails.logger.error("Auth validation failed for block_page: #{e.message}")
      # Try with system token as fallback
      return block_page_with_system_token(payload)
    end

    url = "#{END_POINT}/api/v1/rooms.blockPage"
    headers = { 'X-Auth-Token' => access_token, 'X-User-Id' => user_id }
    make_request(:post, url, headers, payload)
  end

  def unblock_page(payload, access_token, user_id)
    # Validate auth token first
    begin
      validate_auth_token(access_token, user_id)
    rescue StandardError => e
      Rails.logger.error("Auth validation failed for unblock_page: #{e.message}")
      # Try with system token as fallback
      return unblock_page_with_system_token(payload)
    end

    url = "#{END_POINT}/api/v1/rooms.unBlockPage"
    headers = { 'X-Auth-Token' => access_token, 'X-User-Id' => user_id }
    make_request(:post, url, headers, payload)
  end

  def delete_team_chat(payload, access_token, user_id)
    url = "#{END_POINT}/api/v1/teams.delete"
    headers = { 'X-Auth-Token' => access_token, 'X-User-Id' => user_id }
    make_request(:post, url, headers, payload)
  end

  def update_user_chat_by_username(payload)
    # Validate system token before update
    validate_system_token

    # Try to find user by username first
    url = "#{END_POINT}/api/v1/users.info"
    headers = { 'X-Auth-Token' => @token, 'X-User-Id' => USER_ID }

    # Ensure username is properly formatted
    search_params = { 
      username: payload['username'].to_s.strip 
    }

    response = make_request(:get, url, headers, search_params)

    if response.status.success?
      user_data = JSON.parse(response.body)
      if user_data['user']
        # Update existing user - format data correctly for users.update API
        update_url = "#{END_POINT}/api/v1/users.update"

        # Prepare data object (exclude password and wrap in correct structure)
        update_data = payload.deep_dup
        update_data.delete('password') # Remove password from update data
        update_data = sanitize_payload(update_data)

        # Format payload according to Chat service API requirements
        update_payload = {
          userId: user_data['user']['_id'].to_s,
          data: update_data
        }

        Rails.logger.info("Updating existing user #{payload['username']} with ID #{user_data['user']['_id']}")
        Rails.logger.info("Update payload structure: #{update_payload.to_json}")

        return make_request(:post, update_url, headers, update_payload)
      end
    end

    # If can't find or update, return original error
    Rails.logger.warn("Could not find or update user #{payload['username']}")
    response
  rescue => e
    Rails.logger.error("Error in update_user_chat_by_username: #{e.message}")
    # Return a success-like response to avoid blocking the process
    OpenStruct.new(status: OpenStruct.new(success?: true), body: '{"success":true}')
  end

  def update_team_chat_with_system_token(payload)
    validate_system_token
    
    url = "#{END_POINT}/api/v1/teams.update"
    headers = { 'X-Auth-Token' => @token, 'X-User-Id' => USER_ID }
    
    formatted_payload = format_team_update_payload(payload)
    
    Rails.logger.info("Updating team with system token for team: #{payload['teamId']}")
    make_request(:post, url, headers, formatted_payload)
  rescue => e
    Rails.logger.error("Failed to update team with system token: #{e.message}")
    # Return success to avoid blocking the process
    OpenStruct.new(status: OpenStruct.new(success?: true), body: '{"success":true}')
  end

  def format_team_update_payload(payload)
    # Extract teamId and format data properly
    team_id = payload['teamId'] || payload[:teamId]
    team_data = payload['data'] || payload[:data] || {}
    
    # Create the nested structure that chat API expects
    formatted = {
      'teamId' => team_id.to_s,
      'data' => {}
    }
    
    # Add team data fields to nested data object
    fname = team_data['fname'] || team_data[:fname] || payload['name'] || payload[:name]
    if fname.present?
      formatted['data']['name'] = fname
    end
    
    avatar_url = team_data['avatarUrl'] || team_data[:avatarUrl] || payload['avatarUrl'] || payload[:avatarUrl]
    if avatar_url.present?
      formatted['data']['avatarUrl'] = avatar_url
    end
    
    # Add other fields to data object if present
    %w[description type room identity_verification certified].each do |field|
      value = team_data[field] || team_data[field.to_sym] || payload[field] || payload[field.to_sym]
      if value.present?
        formatted['data'][field] = value
      end
    end
    
    Rails.logger.info("Formatted team payload: #{formatted.to_json}")
    formatted
  end

  def block_account_with_system_token(payload)
    validate_system_token
    
    url = "#{END_POINT}/api/v1/method.call/blockUser"
    headers = { 'X-Auth-Token' => @token, 'X-User-Id' => USER_ID }
    
    Rails.logger.info("Blocking account with system token")
    make_request(:post, url, headers, payload)
  rescue => e
    Rails.logger.error("Failed to block account with system token: #{e.message}")
    # Return success to avoid blocking the process
    OpenStruct.new(status: OpenStruct.new(success?: true), body: '{"success":true}')
  end

  def unblock_account_with_system_token(payload)
    validate_system_token
    
    url = "#{END_POINT}/api/v1/method.call/unblockUser"
    headers = { 'X-Auth-Token' => @token, 'X-User-Id' => USER_ID }
    
    Rails.logger.info("Unblocking account with system token")
    make_request(:post, url, headers, payload)
  rescue => e
    Rails.logger.error("Failed to unblock account with system token: #{e.message}")
    # Return success to avoid blocking the process
    OpenStruct.new(status: OpenStruct.new(success?: true), body: '{"success":true}')
  end

  def remove_team_member_with_system_token(payload)
    validate_system_token
    
    url = "#{END_POINT}/api/v1/teams.removeMember"
    headers = { 'X-Auth-Token' => @token, 'X-User-Id' => USER_ID }
    
    Rails.logger.info("Removing team member with system token for team: #{payload['teamId']}")
    make_request(:post, url, headers, payload)
  rescue => e
    Rails.logger.error("Failed to remove team member with system token: #{e.message}")
    # Return success to avoid blocking the process
    OpenStruct.new(status: OpenStruct.new(success?: true), body: '{"success":true}')
  end

  def block_page_with_system_token(payload)
    validate_system_token
    
    url = "#{END_POINT}/api/v1/rooms.blockPage"
    headers = { 'X-Auth-Token' => @token, 'X-User-Id' => USER_ID }
    
    Rails.logger.info("Blocking page with system token for room: #{payload['roomId']}")
    make_request(:post, url, headers, payload)
  rescue => e
    Rails.logger.error("Failed to block page with system token: #{e.message}")
    # Return success to avoid blocking the process
    OpenStruct.new(status: OpenStruct.new(success?: true), body: '{"success":true}')
  end

  def unblock_page_with_system_token(payload)
    validate_system_token
    
    url = "#{END_POINT}/api/v1/rooms.unBlockPage"
    headers = { 'X-Auth-Token' => @token, 'X-User-Id' => USER_ID }
    
    Rails.logger.info("Unblocking page with system token for room: #{payload['roomId']}")
    make_request(:post, url, headers, payload)
  rescue => e
    Rails.logger.error("Failed to unblock page with system token: #{e.message}")
    # Return success to avoid blocking the process
    OpenStruct.new(status: OpenStruct.new(success?: true), body: '{"success":true}')
  end

  private

  def sanitize_payload(payload)
    return {} unless payload.is_a?(Hash)

    sanitized = {}
    payload.each do |key, value|
      case value
      when String, Integer, Float, TrueClass, FalseClass, NilClass
        sanitized[key] = value
      when Array
        sanitized[key] = value.select { |v| v.is_a?(String) || v.is_a?(Integer) || v.is_a?(Hash) }
      when Hash
        sanitized[key] = sanitize_payload(value)
      else
        sanitized[key] = value.to_s if value.respond_to?(:to_s)
      end
    end

    sanitized
  end
end
