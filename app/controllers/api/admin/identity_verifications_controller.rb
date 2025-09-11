# frozen_string_literal: true

class Api::Admin::IdentityVerificationsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_identity_verification, only: [:show, :update]
  before_action :check_rejected_reason, only: [:update]

  def index
    @identity_verifications = load_identity_verifications.page(params[:page]).per(limit_param(20))
    render json: @identity_verifications, adapter: :json, each_serializer: REST::IdentityVerificationSerializer,
    root: 'data', meta: { total: load_identity_verifications.count }
  end

  def show
    render json: @identity_verification, serializer: REST::IdentityVerificationSerializer
  end

  def update
    if @identity_verification.status == 'pending' && params[:status] == 'approved'
      @identity_verification.update!(status: :approved, note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id)
      @identity_verification.account.update!(identity_verification: true)
      Page.where(account_id: @identity_verification.account.id, page_type: 'personal').update_all(identity_verification: true, updated_at: Time.now.utc, approval_time: Time.now.utc)
      NotifyService.new.call(@identity_verification.account, :approved_identity_verification, @identity_verification)
    elsif @identity_verification.status == 'pending' && params[:status] == 'rejected'
      @identity_verification.update!(status: :rejected, note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id)
      NotifyService.new.call(@identity_verification.account, :rejected_identity_verification, @identity_verification)
    else
      raise Mastodon::NotPermittedError
    end
    render json: @identity_verification, serializer: REST::IdentityVerificationSerializer
    return
  end

  private

  def set_identity_verification
    @identity_verification = IdentityVerification.find_by!(id: params[:id])
  end

  def load_identity_verifications
    @identity_verifications = IdentityVerification.reorder(id: :desc)
    @identity_verifications = @identity_verifications.reorder(created_at: :desc) if params[:sort_by] == 'lastest'
    @identity_verifications = @identity_verifications.reorder(created_at: :asc) if params[:sort_by] == 'oldest'
    @identity_verifications = @identity_verifications.merge(IdentityVerification.where(account_approve_id: params[:account_approve_id])) if params[:account_approve_id]
    @identity_verifications = @identity_verifications.merge(IdentityVerification.where(id: params[:id])) if params[:id]
    @identity_verifications = @identity_verifications.merge(IdentityVerification.where(status: params[:status])) if params[:status]
    @identity_verifications = @identity_verifications.merge(IdentityVerification.where(account_id: Account.search_by_name(params[:q]).select(:id))) if params[:q]
    @identity_verifications = @identity_verifications.merge(IdentityVerification.search_by_name(params[:name])) if params[:name].present?
    @identity_verifications = @identity_verifications.merge(IdentityVerification.search_by_phone_number(params[:phone_number])) if params[:phone_number].present?
    @identity_verifications
  end

  def check_rejected_reason
    if @identity_verification.status == 'pending' && params[:status] == 'rejected' && params[:note].nil?
      render json: { message: 'error', error: true, reason: "Lý do từ chối không được để trống." }, status: 422
    end
  end
end
