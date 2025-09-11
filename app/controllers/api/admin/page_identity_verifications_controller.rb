# frozen_string_literal: true

class Api::Admin::PageIdentityVerificationsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_identity_verification, only: [:show, :update]

  def index
    @identity_verifications = load_identity_verifications.page(params[:page]).per(limit_param(20))
    render json: @identity_verifications, adapter: :json, each_serializer: REST::Page::PageIdentityVerificationSerializer,
           root: 'data', meta: { total: load_identity_verifications.count }
  end

  def show
    render json: @identity_verification, serializer: REST::Page::PageIdentityVerificationSerializer
  end

  def update
    if @identity_verification.status == 'pending' && params[:status] == 'approved'
      @identity_verification.update!(status: :approved, note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id)
      @identity_verification.page.update!(identity_verification: true, approval_time: Time.zone.now)
      NotifyService.new.call(@identity_verification.account, :approved_page_identity_verification, @identity_verification)
    elsif @identity_verification.status == 'pending' && params[:status] == 'rejected'
      if params[:note].nil?
        raise Mastodon::ValidationError, 'Lý do từ chối không được để trống'
      else
        @identity_verification.update!(status: :rejected, note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id)
        NotifyService.new.call(@identity_verification.account, :rejected_page_identity_verification, @identity_verification)
      end
    else
      raise Mastodon::NotPermittedError
    end
    render json: @identity_verification, serializer: REST::Page::PageIdentityVerificationSerializer
  end

  private

  def set_identity_verification
    @identity_verification = PageIdentityVerification.find_by!(id: params[:id])
  end

  def load_identity_verifications
    @identity_verifications = PageIdentityVerification.reorder(id: :desc)
    @identity_verifications = @identity_verifications.merge(PageIdentityVerification.where(status: params[:status])) if params[:status]
    @identity_verifications = @identity_verifications.where(page_id: params[:page_id]) if params[:page_id]
    
    @identity_verifications
  end
end
