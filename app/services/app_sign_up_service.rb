# frozen_string_literal: true

class AppSignUpService < BaseService
  include AccountSync
  def call(app, remote_ip, params)
    return unless allowed_registrations?
    user_params           = params.slice(:email, :password, :agreement, :locale, :provider, :uid, :confirmed_at, :phone_number, :email_verified, :is_private_email)
    account_params        = params.slice(:username, :display_name, :reset_password_required)
    information_params    = params.slice(:birth_date, :birth_month, :birth_year, :gender, :phone_number)
    invite_request_params = { text: params[:reason] }
    user                  = User.create!(user_params.merge(created_by_application: app, sign_up_ip: remote_ip, password_confirmation: user_params[:password], account_attributes: account_params, invite_request_attributes: invite_request_params))
    UserMailer.welcome(user).deliver_later!
    AccountGeneralInformation.create!(information_params.merge(account_id: user[:account_id]))
    DistributeNewAccountWorker.perform_async(user[:account_id])
    token = Doorkeeper::AccessToken.create!(application: app,
                                            resource_owner_id: user.id,
                                            scopes: app.scopes,
                                            expires_in: Doorkeeper.configuration.access_token_expires_in,
                                            use_refresh_token: Doorkeeper.configuration.refresh_token_enabled?)

    tokens = Doorkeeper::AccessToken.where(resource_owner_id: user.id, revoked_at: nil).select(:token, :id)
    tokens = tokens.map(&:attributes)
    update_user_chat({ _id: user.account_id.to_s, token: tokens })
    unless user.email.include?('@emso.vn')
      RealUserProducer.call({ "id": user.account_id.to_s, "fullName": user.account.display_name, "email": user.email, "verified": user.account&.identity_verification ? 'verified' : 'unverified' })
    end
    token
  end

  private

  def allowed_registrations?
    Setting.registrations_mode != 'none' && !Rails.configuration.x.single_user_mode
  end
end
