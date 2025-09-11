class Api::V1::AccountRequestCertificationsController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :write }
  before_action :require_user!

  def create
    min_follow_count = 100
    # raise Mastodon::ValidationError, 'Tài khoản chưa xác minh danh tính' unless current_account.identity_verification
    # raise Mastodon::ValidationError, "Số lượng người theo dõi phải lớn hơn #{min_follow_count}" unless current_account.followers_count > min_follow_count

    # Cột account_id không được điều chỉnh là unique nên không dùng được upsert_all
    account_request_certification = AccountRequestCertification.find_by(account: current_account)
    if account_request_certification.nil?
      # AccountRequestCertification.create!(account: current_account, description: params[:description], status: :pending)
      payload =
        {
          "id": current_account.id.to_s,
          "full_name": current_account.display_name,
          "email": current_user.email,
          "subject": 'Yêu cầu tick xanh cho tài khoản cá nhân',
          "type": 'tick',
          "phone_number": current_user.phone_number,
          "detailed_description": params[:description],
          "attachment_url": [],

        }
      ContactMessageProducer.call(payload)
      render_empty_success
      return
    end
    if account_request_certification && account_request_certification.status == 'approved'
      raise Mastodon::ValidationError, 'Tài khoản đã xác minh'
    else
      payload =
        {
          "id": current_account.id.to_s,
          "full_name": current_account.display_name,
          "email": current_user.email,
          "subject": 'Yêu cầu tick xanh cho tài khoản cá nhân',
          "type": 'tick',
          "phone_number": current_user.phone_number,
          "detailed_description": params[:description],
          "attachment_url": [],

        }
      ContactMessageProducer.call(payload)
      # account_request_certification.update(description: params[:description], status: :pending)
    end
    render_empty_success
  end

  def index
    @account_request_certification = AccountRequestCertification.find_by!(account: current_account)
    render json: @account_request_certification, serializer: REST::AccountRequestCertificationSerializer
  end
end
