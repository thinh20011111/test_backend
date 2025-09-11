# frozen_string_literal: true

class Api::Admin::EarnMoneysController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_earn_money, only: [:show, :update]

  def index
    @earn_moneys = load_earn_moneys.page(params[:page]).per(limit_param(20))
    render json: @earn_moneys, adapter: :json, each_serializer: REST::EarnMoneySerializer,
           root: 'data', meta: { total: load_earn_moneys.count }
  end

  def show
    render json: @earn_money, serializer: REST::EarnMoneySerializer
  end

  def update
    if @earn_money.status == 'pending' && params[:status] == 'approved'
      @earn_money.update!(status: :approved, note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id)
      @earn_money.entity.update!(earn_money: true)
      @account = Account.find(@earn_money.account_id)
      NotifyService.new.call(@account, :approved_earn_money, @earn_money)
    elsif @earn_money.status == 'pending' && params[:status] == 'rejected'
      if params[:note].nil?
        render json: { message: 'error', error: true, reason: "Lý do từ chối không được để trống." }, status: 422
      else
        @earn_money.update!(status: :rejected, note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id)
        @account = Account.find(@earn_money.account_id)
        NotifyService.new.call(@account, :rejected_earn_money, @earn_money)
      end
    else
      raise Mastodon::NotPermittedError
    end
    render json: @earn_money, serializer: REST::EarnMoneySerializer
  end

  private

  def set_earn_money
    @earn_money = EarnMoney.find_by!(id: params[:id])
  end

  def load_earn_moneys
    @earn_moneys = EarnMoney.reorder(id: :desc)
    @earn_moneys = @earn_moneys.reorder(created_at: :desc) if params[:sort_by] == 'lastest'
    @earn_moneys = @earn_moneys.reorder(created_at: :asc) if params[:sort_by] == 'oldest'
    @earn_moneys = @earn_moneys.merge(EarnMoney.where(id: params[:id])) if params[:id]
    @earn_moneys = @earn_moneys.merge(EarnMoney.where(entity_id: params[:entity_id])) if params[:entity_id]
    @earn_moneys = @earn_moneys.merge(EarnMoney.where(entity_type: params[:entity_type])) if params[:entity_type]
    @earn_moneys = @earn_moneys.merge(EarnMoney.where(status: params[:status])) if params[:status]
    @earn_moneys = @earn_moneys.merge(EarnMoney.where(account_approve_id: params[:account_approve_id])) if params[:account_approve_id]
    if params[:q]
      entity_ids = Account.search_by_name(params[:q]).pluck(:id) + Page.search_by_title(params[:q]).pluck(:id) + Group.search_by_title(params[:q]).pluck(:id)
      @earn_moneys = @earn_moneys.merge(EarnMoney.where(entity_id: entity_ids.flatten.uniq))
    end
    @earn_moneys
  end
end
