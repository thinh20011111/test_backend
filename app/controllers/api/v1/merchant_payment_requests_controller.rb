# frozen_string_literal: true
class Api::V1::MerchantPaymentRequestsController < Api::BaseController
  include Authorization
  include RoutingHelper
  before_action :require_user!
  before_action :set_merchant_payment_request, only: [:show, :update, :destroy]

  def index
    @list_merchant_payment_request = cache_collection_paginated_by_id(load_merchant_payment_requests,
                                                                      MerchantPaymentRequest,
                                                                      limit_param(DEFAULT_STATUSES_LIMIT),
                                                                      params_slice(:max_id, :since_id, :min_id, :offset))
    render json: @list_merchant_payment_request, adapter: :json, each_serializer: REST::Marketplace::MerchantPaymentRequestSerializer,
           root: 'data', meta: { total: load_merchant_payment_requests.count }
  end

  def show
    render json: @merchant_payment_request, serializer: REST::Marketplace::MerchantPaymentRequestSerializer
  end

  def create
    @merchant_payment_request = MerchantPaymentRequest.create!(merchant_payment_request_params.merge(account_id: current_account.id, status: 'pending'))
    render json: @merchant_payment_request, serializer: REST::Marketplace::MerchantPaymentRequestSerializer
  end

  private

  def merchant_payment_request_params
    params.permit(
      :type_request,
      :amount,
      :description
    )
  end

  def set_merchant_payment_request
    @merchant_payment_request = MerchantPaymentRequest.find_by!(id: params[:id])
  end

  def load_merchant_payment_requests
    cached_merchant_payment_requests
  end

  def cached_merchant_payment_requests
    @merchant_payment_requests = MerchantPaymentRequest.order(id: :desc)
    @merchant_payment_requests = @merchant_payment_requests.merge(MerchantPaymentRequest.where(account_id: current_account.id)) if truthy_param?(:only_current_user)
    @merchant_payment_requests = @merchant_payment_requests.merge(MerchantPaymentRequest.where(status: params[:status])) if params[:status]
    if params[:start_date].present? && params[:due_date].present?
      start_date = Time.zone.parse(params[:start_date])
      due_date = Time.zone.parse(params[:due_date])
      start_of_start_date = start_date.beginning_of_day
      end_of_due_date = due_date.end_of_day

      @merchant_payment_requests = @merchant_payment_requests.merge(MerchantPaymentRequest.where(created_at: start_of_start_date..end_of_due_date))
    end

    @merchant_payment_requests
  end
end
