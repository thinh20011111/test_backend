# frozen_string_literal: true

class Api::Admin::AccountRequestCertificationsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_request, only: [:show, :verify_respond, :update]

  def index
    @request = load_request_certificate.page(params[:page]).per(limit_param(20))
    render json: @request, adapter: :json, each_serializer: REST::AccountRequestCertificationSerializer,
           root: 'data', meta: { total: load_request_certificate.count }
  end

  def approve_request
    account = Account.find(params[:account_id])
    account.update(certified: true)
    render_empty_success
  end

  def verify_respond
    if current_account.user.moderator? || current_account.user.admin?
      ApplicationRecord.transaction do
        if @request.status == 'pending'
          if params[:status] == 'rejected'
            if params[:note].nil?
              render json: { message: 'error', error: true, reason: 'Lý do từ chối không được để trống.' }, status: 422
            else
              @request.update(status: 'rejected', note: params[:note], staff: current_account, account_approve_id: current_account.id)
              # LocalNotificationWorker.perform_async(@request.account.id, @request.id, @request.class.name, :response_account_request, current_account.id)
              LocalNotificationProducer.call({ receiver_account_id: @request.account.id, activity_id: @request.id, activity_class_name: @request.class.name, type: :response_account_request, from_account_id: current_account.id })
              render json: { message: 'verify_respond', type: params[:status], reason: params[:note] }
            end
          elsif params[:status] == 'approved'
            @request.update(status: 'approved', note: params[:note], staff: current_account, account_approve_id: current_account.id)
            @request.account.update(certified: true)
            # LocalNotificationWorker.perform_async(@request.account.id, @request.id, @request.class.name, :response_account_request, current_account.id)
            LocalNotificationProducer.call({ receiver_account_id: @request.account.id, activity_id: @request.id, activity_class_name: @request.class.name, type: :response_account_request, from_account_id: current_account.id })
            render_empty_success
          end
        else
          render json: { message: 'error', error: true }, status: 422
        end
      end
    else
      render json: { message: 'error', error: true }, status: 422
    end
  end

  private

  def set_request
    @request = AccountRequestCertification.find_by!(id: params[:id])
  end

  def load_request_certificate
    scope = AccountRequestCertification.reorder(updated_at: :desc)
    scope = scope.reorder(created_at: :desc) if params[:sort_by] == 'lastest'
    scope = scope.reorder(created_at: :asc) if params[:sort_by] == 'oldest'
    scope = scope.where(status: params[:status]) if params[:status].present?
    scope = scope.where(account_approve_id: params[:account_approve_id]) if params[:account_approve_id]
    scope = scope.where(account_id: params[:account_id]) if params[:account_id]
    scope = scope.where(id: params[:id]) if params[:id]
    scope
  end
end
