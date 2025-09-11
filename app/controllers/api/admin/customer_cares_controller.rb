# frozen_string_literal: true

class Api::Admin::CustomerCaresController < Api::BaseController
  include Authorization
  include RoutingHelper
  before_action :set_customer_care, only: [:show, :update, :destroy]
  
  def index
    @customer_care = load_customer_care.page(params[:page]).per(limit_param(20))
    render json: @customer_care, adapter: :json, each_serializer: REST::CustomerCareSerializer,
                 root: 'data', meta: { total: load_customer_care.count }
  end
  
  def show
    render json: @customer_care, serializer: REST::CustomerCareSerializer
  end
  
  def create
    Page.find_by!(id: customer_care_params[:page_id])

    @customer_care = CustomerCare.new(customer_care_params.merge(account_id: current_account.id))
    @customer_care.save
    render json: @customer_care, serializer: REST::CustomerCareSerializer
  end
  
  def update
    @customer_care.update(describe: customer_care_params[:describe])
    render json: @customer_care, serializer: REST::CustomerCareSerializer
  end
  
  def destroy
    @customer_care.destroy
    render_empty_success
  end
  
  private
  
  def set_customer_care
    @customer_care = CustomerCare.find(params[:id])
  end
  
  def customer_care_params
    params.permit(:describe, :page_id)
  end

  def load_customer_care
    @customer_care = CustomerCare.reorder(id: :desc)
  
    @customer_care = @customer_care.where(page_id: params[:page_id]) if params[:page_id].present?
    @customer_care
  end
end
