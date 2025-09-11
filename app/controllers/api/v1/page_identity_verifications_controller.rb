# frozen_string_literal: true

class Api::V1::PageIdentityVerificationsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :set_identiy_verification, only: [:update, :show]

  def show
    render json: @business_verification, serializer: REST::Page::PageIdentityVerificationSerializer
  end

  def create
    page = Page.includes(:page_accounts).where(page_accounts: { account_id: current_account.id, role: [:owner, :admin] }).find(identiy_verification_params[:page_id])
    if page.identity_verification?
      raise Mastodon::ValidationError, 'Trang này đã được xác thực'
    end

    if identiy_verification_params[:company].blank? || identiy_verification_params[:tax_code].blank?
      raise Mastodon::ValidationError, 'Yêu cầu điền đầy đủ thông tin'
    end

    if identiy_verification_params[:business_registration_id]
      @business_registration = MediaAttachment.find_by!(account: current_account, id: identiy_verification_params[:business_registration_id])
      @business_registration.update!(attachment_linked: true)
    end

    @business_verification = PageIdentityVerification.where(page_id: page.id).first_or_create(identiy_verification_params.merge(account_id: current_account.id, status: :pending))
    page.update(pending_identity: true)
    render_empty_success
  end

  def update
    page = Page.includes(:page_accounts).where(page_accounts: { account_id: current_account.id, role: [:admin, :moderator, :owner] }).find(identiy_verification_params[:id])
    if page.identity_verification?
      raise Mastodon::ValidationError, 'Trang này đã được xác thực'
    end

    if identiy_verification_params[:company].blank? || identiy_verification_params[:tax_code].blank?
      raise Mastodon::ValidationError, 'Yêu cầu điền đầy đủ thông tin'
    end

    @identity_card_business_registration = set_identity_business_registration

    if @business_verification.status == 'pending'
      raise Mastodon::ValidationError, 'Yêu cầu xác minh danh tính cá nhân đang được EMSO xử lý, xin vui lòng chờ kết quả.'
    elsif @business_verification.status == 'rejected'
      @business_verification.update!(business_registration: @identity_card_business_registration,
                                     status: :pending,
                                     tax_code: params[:tax_code],
                                     company: params[:company])
      render json: @business_verification, serializer: REST::Page::PageIdentityVerificationSerializer
    else
      raise Mastodon::ValidationError, 'Không thể cập nhật'
    end
  end

  private

  def set_identity_business_registration
    if params[:business_registration_id]
      media = MediaAttachment.find_by!(account: current_account, id: params[:business_registration_id])
      media.update!(attachment_linked: true)
      media
    end
  end

  def set_identiy_verification
    @business_verification = PageIdentityVerification.find_by!(page_id: params[:id])
  end

  def identiy_verification_params
    params.permit(:id, :tax_code, :company, :business_registration_id, :page_id)
  end
end
