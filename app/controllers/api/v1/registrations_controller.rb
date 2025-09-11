# frozen_string_literal: true

class Api::V1::RegistrationsController < Api::BaseController
  skip_before_action :require_authenticated_user!, only: [:create, :authorization]
  before_action :require_user!, only: [:change_password, :valid_password]
  APPLE_KEYS_URL = 'https://appleid.apple.com/auth/keys'

  def create
    # raise Mastodon::ValidationError, 'Hệ thống đang bảo trì'
    if account_params[:provider] && account_params[:uid]
      confirmed_at = Time.now.utc
    end
    if params[:phone_number].empty?
      params[:phone_number] = nil
    end
    birth_date = begin
      DateTime.parse "#{params[:birth_date]}/#{params[:birth_month]}/#{params[:birth_year]}"
    rescue
      raise Mastodon::ValidationError, 'Ngày sinh nhật không hợp lệ'
    end
    if birth_date.present? && birth_date > 14.years.ago
      raise Mastodon::ValidationError, 'Bạn chưa đủ tuổi để đăng ký mạng xã hội EMSO, Vui lòng đề nghị người giám hộ của bạn đăng ký tài khoản'
    end
    application = Doorkeeper::Application.find_by(superapp: true)
    token    = AppSignUpService.new.call(application, request.remote_ip, account_params.merge(locate: 'vi', confirmed_at: confirmed_at, agreement: true))
    response = Doorkeeper::OAuth::TokenResponse.new(token)

    headers.merge!(response.headers)

    self.response_body = Oj.dump(response.body)
    self.status        = response.status
  rescue ActiveRecord::RecordInvalid => e
    render json: ValidationErrorFormatter.new(e, 'account.username': :username, 'invite_request.text': :reason).as_json, status: :unprocessable_entity
  end

  def authorization
    raise Mastodon::ValidationError, 'Hệ thống đang tạm ngừng đăng ký mới' unless $redis.get('config:register')
    application = Doorkeeper::Application.find_by(superapp: true)
    url = "https://www.googleapis.com/oauth2/v3/userinfo?access_token=#{params['access_token']}"
    response = HTTP.get(url)
    if response.code != 200
      render json: response.parse
    else
      data = response.parse
      user = User.where(email: data['email']).first

      if user
        user&.update(uid: data['sub'], provider: :google_oauth2, confirmed_at: Time.now.utc) if user[:uid].nil?
        token = Doorkeeper::AccessToken.find_or_create_for(application: application,
                                                           resource_owner: user,
                                                           scopes: application.scopes,
                                                           expires_in: Doorkeeper.configuration.access_token_expires_in,
                                                           use_refresh_token: Doorkeeper.configuration.refresh_token_enabled?)
      else
        # raise Mastodon::ValidationError, 'Hệ thống đang bảo trì'
        username = data[:email.to_s].split('@')[0]
        count_username = Account.where(username: username).count
        username = "#{username}#{count_username}" if count_username.positive?
        authorization_params = { username: username, display_name: data[:name.to_s], email: data[:email.to_s], uid: data[:sub.to_s],
          provider: :google_oauth2, confirmed_at: Time.now.utc, password: SecureRandom.hex(8),
          agreement: true, locale: :vi, reset_password_required: true }
        token = AppSignUpService.new.call(application, request.remote_ip, authorization_params)
      end
      response = Doorkeeper::OAuth::TokenResponse.new(token)
      render json: Oj.dump(response.body),
             status: response.status
    end
  end

  def apple
    application = Doorkeeper::Application.find_by(superapp: true)
    identity_token = params[:identity_token]

    begin
      apple_public_keys = fetch_apple_public_keys

      public_key = find_public_key(apple_public_keys, identity_token)

      if public_key
        decoded_token = JWT.decode(identity_token, public_key, true, { algorithm: 'RS256' })

        payload = decoded_token.first

        user = User.where(email: payload['email']).first || User.where(uid: payload['sub']).first

        if user
          if user[:uid].nil?
            user.update(uid: payload['sub'], provider: :apple, confirmed_at: Time.now.utc, email_verified: payload['email_verified'], is_private_email: payload['is_private_email'])
          end
          token = Doorkeeper::AccessToken.find_or_create_for(application: application,
                                                             resource_owner: user,
                                                             scopes: application.scopes,
                                                             expires_in: Doorkeeper.configuration.access_token_expires_in,
                                                             use_refresh_token: Doorkeeper.configuration.refresh_token_enabled?)
        else
          username = if payload['is_private_email'] && params[:full_name].present?
                       params[:full_name]
                     else
                       payload['email'].split('@')[0]
                     end
          count_username = Account.where(username: username).count
          username = "#{username}#{count_username}" if count_username.positive?
          authorization_params = { username: username,
                                   display_name: username,
                                   email: payload['email'],
                                   uid: payload['sub'],
                                   provider: :apple,
                                   confirmed_at: Time.now.utc,
                                   password: SecureRandom.hex(8),
                                   agreement: true,
                                   locale: :vi,
                                   reset_password_required: true,
                                   email_verified: payload['email_verified'],
                                   is_private_email: payload['is_private_email'] }
          token = AppSignUpService.new.call(application, request.remote_ip, authorization_params)
        end
        response = Doorkeeper::OAuth::TokenResponse.new(token)
        render json: Oj.dump(response.body), status: response.status
      else
        render json: { error: 'Public key not found' }, status: :unauthorized
      end
    rescue JWT::DecodeError
      render json: { error: 'Invalid token' }, status: :unauthorized
    end
  end

  def confirm_phone_number
    application = Doorkeeper::Application.find_by(superapp: true)
    url = "https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=#{ENV['KEY_PHONE_NUMBER']}"
    idToken = params[:idToken]
    data = { idToken: idToken }
    response = HTTP.post(url, json: data)
    response_data = JSON.parse(response.body.to_s)
    if response.code == 200
      phone_number = response_data['users'].first['phoneNumber']
      phone_number = phone_number.sub('+84', '0')
      delivery_address = DeliveryAddress.find_by(phone_number: phone_number, account_id: current_account.id)

      if delivery_address
        delivery_address.update(phone_number: phone_number, verify: true)
      end

      render json: { message: 'Số điện thoại đã được xác thực' }
    else
      render json: { error: 'Record not found' }, status: 404
    end
  end

  def confirm_registered_phone_number
    application = Doorkeeper::Application.find_by(superapp: true)
    url = "https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=#{ENV['KEY_PHONE_NUMBER']}"
    idToken = params[:idToken]
    data = { idToken: idToken }
    response = HTTP.post(url, json: data)
    response_data = JSON.parse(response.body.to_s)

    if response.code == 200
      phone_number = response_data['users'].first['phoneNumber']
      phone_number = phone_number.sub('+84', '0')
      user = User.where(phone_number: current_user.phone_number, id: current_user.id)

      if user
        user.update(phone_number: phone_number, verify: true)
      end

      render json: { message: 'Số điện thoại đã được xác thực' }
    else
      render json: { error: 'Record not found' }, status: 404
    end
  end

  def check_phone_number_verification
    requested_phone_number = params[:phone_number]
    delivery_address_exists = DeliveryAddress.where(phone_number: requested_phone_number, verify: true).exists?
    user_exists = User.where(phone_number: requested_phone_number, verify: true).exists?

    if delivery_address_exists || user_exists
      render json: { verify: true }
    else
      render json: { verify: false }
    end
  end

  def verify_otp
    @user = User.find_by(otp_code: verify_otp_params['otp_code'], email: verify_otp_params['email'])
    if @user.nil?
      raise Mastodon::ValidationError, 'Mã OTP không đúng'
    end

    render json: { token: @user.reset_password_token }
  end

  def reset_password_instructions
    @user = User.find_by(email: forgot_password_params[:email])
    if @user.present?
      @user.send_reset_password_instructions
      render_empty_success
    else
      raise Mastodon::ValidationError, 'No such email.'
    end
  end

  def reset_password
    @user = User.find_by(reset_password_token: params['reset_password_token'])

    if params[:new_password].length <= 8 || params[:new_password_confirmation].length <= 8
      raise Mastodon::ValidationError, 'Nhập mật khẩu phải lớn hơn 8 kí tự'
    end
    if @user.nil? || !@user.reset_password_period_valid?
      raise Mastodon::ValidationError, 'Password reset period expired, please resend reset email'
    else
      @user.account.update(reset_password_required: false)
      @user.reset_password(params[:new_password], params[:new_password_confirmation])
    end
    if truthy_param?(:revoke_token)
      Doorkeeper::AccessToken.where(resource_owner_id: @user.id).map(&:revoke)
      @user.account.sync_marketplace
      @user.account.update_user
    end

    render_empty_success
  end

  def change_password
    if !current_user.valid_password?(params[:current_password]) && !current_account.reset_password_required
      raise Mastodon::ValidationError, 'Mật khẩu hiện tại không đúng !'
    end
    current_account.update(reset_password_required: false)
    current_user.reset_password(params[:new_password], params[:new_password_confirmation])
    if truthy_param?(:revoke_token)
      Doorkeeper::AccessToken.where(resource_owner_id: current_user.id).map(&:revoke)
      current_account.sync_marketplace
      current_account.update_user
    end

    # UserMailer.reset_password_instructions(current_user, '123456').deliver_now! //for test, can delete
    render_empty_success
  end

  def valid_password
    unless current_user.valid_password?(params[:current_password])
      raise Mastodon::ValidationError, 'Mật khẩu hiện tại không đúng !'
    end
    render_empty_success
  end

  def reconfirmation_instructions
    @user = User.find_by(email: forgot_password_params[:email])
    if @user.nil?
      raise Mastodon::ValidationError, 'Confirmation period expired'
    elsif @user.confirmed?
      raise Mastodon::ValidationError, 'User has been confirmed'
    else
      @user.resend_confirmation_instructions
    end
    render_empty_success
  end

  def validate_email
    if validate_email_param[:email].nil?
      raise Mastodon::ValidationError, 'The email is not empty'
    end
    @user = User.find_by(email: validate_email_param[:email])
    if @user
      raise Mastodon::ValidationError, 'The email has already been taken'
    end
    render_empty_success
  end

  private

  def account_params
    params.permit(:username, :email, :password, :locale, :reason, :display_name, :provider, :uid, :birth_date, :birth_month, :birth_year, :gender, :phone_number)
  end

  def forgot_password_params
    params.permit(:email)
  end

  def reset_password_params
    params.permit(:reset_password_token, :new_password, :new_password_confirmation)
  end

  def validate_email_param
    params.permit(:email)
  end

  def verify_otp_params
    params.permit(:otp_code, :email)
  end

  def fetch_apple_public_keys
    response = HTTP.get(APPLE_KEYS_URL)

    return nil unless response.code == 200

    JSON.parse(response.body.to_s)['keys']
  end

  def find_public_key(apple_public_keys, token)
    header_segment = token.split('.').first
    header = JSON.parse(Base64.urlsafe_decode64(header_segment))
    kid = header['kid']

    key_data = apple_public_keys.find { |key| key['kid'] == kid }
    return nil unless key_data

    e = Base64.urlsafe_decode64(key_data['e'])
    n = Base64.urlsafe_decode64(key_data['n'])

    # Construct the public key
    OpenSSL::PKey::RSA.new.tap do |key|
      key.set_key(OpenSSL::BN.new(n, 2), OpenSSL::BN.new(e, 2), nil)
    end
  end
end
