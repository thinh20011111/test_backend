class Api::V1::SyncUsersController < Api::BaseController
  PLACES_PER_PAGE = 50

  include Authorization
  include AccountSync
  before_action :require_user!

  def create
    accounts = Account.all
    accounts.each do |account|
      next if account.user.nil?
      token = Doorkeeper::AccessToken.where(resource_owner_id: account.user.id, revoked_at: nil).select(:token, :id)
      token = token.map(&:attributes)
      password = SecureRandom.hex(8)
      body = {
        "account_id": account.id.to_s,
        "display_name": account.display_name,
        "email": account.user.email,
        "password": password,
        "password_confirmation": password,
        "username": account.username,
        "tokens": token.pluck('token'),
        "user_id": account.user.id,
        "earn_money": account.earn_money,
        "identity_verification": account.identity_verification,
        "certified": account.certified,
        "phone_number": account.user.phone_number,
      }

      sync_user_marketplace(body)
    end

    render_empty_success
  end
end
