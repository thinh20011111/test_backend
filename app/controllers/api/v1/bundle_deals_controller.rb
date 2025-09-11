# frozen_string_literal: true
class Api::V1::BundleDealsController < Api::BaseController
  include Authorization
  include RoutingHelper
  before_action :require_user!
  before_action :set_bundle_deal, only: [:show, :update, :destroy]
  MIN_START_TIME_OFFSET = 60.minutes.freeze

  def index
    @list_bundle_deal = cache_collection_paginated_by_id(load_bundle_deals,
                                                         BundleDeal,
                                                         limit_param(DEFAULT_STATUSES_LIMIT),
                                                         params_slice(:max_id, :since_id, :min_id, :offset))
    render json: @list_bundle_deal, adapter: :json, each_serializer: REST::Marketplace::BundleDealSerializer,
           root: 'data', meta: { total: load_bundle_deals.count }
  end

  def show
    render json: @bundle_deal, serializer: REST::Marketplace::BundleDealSerializer
  end

  def create
    @page = Page.find_by!(id: bundle_deal_params[:page_id])
    authorize @page, :update?

    validate_bundle_deal_params!

    @bundle_deals = BundleDeal.create!(bundle_deal_params.merge(account_id: current_account.id, status: :upcoming))
    render json: @bundle_deals, serializer: REST::Marketplace::BundleDealSerializer
  end

  def update
    authorize @bundle_deal.page, :update?
    validate_bundle_deal_params!
    unless @bundle_deal.status == 'upcoming'
      raise Mastodon::ValidationError, 'Không thể cập nhật combo khuyến mãi'
    end
    @bundle_deal.update!(bundle_deal_params)

    render json: @bundle_deal, serializer: REST::Marketplace::BundleDealSerializer
  end

  def destroy
    authorize @bundle_deal.page, :destroy?
    unless @bundle_deal.status == 'upcoming'
      raise Mastodon::ValidationError, 'Không thể xóa combo khuyến mãi'
    end
    @bundle_deal.destroy!
    render_empty_success
  end

  private

  def bundle_deal_params
    params.permit(
      :page_id,
      :name,
      :start_time,
      :end_time,
      :bundle_deal_type,
      :purchase_limit,
      tier_1: [],
      tier_2: [],
      tier_3: [],
      product_ids: []
    )
  end

  def set_bundle_deal
    @bundle_deal = BundleDeal.find_by!(id: params[:id])
  end

  def load_bundle_deals
    cached_bundle_deals
  end

  def cached_bundle_deals
    @bundle_deals = BundleDeal.order(id: :desc)
    @bundle_deals = @bundle_deals.merge(BundleDeal.where(page_id: params[:page_id])) if params[:page_id]
    @bundle_deals = @bundle_deals.merge(BundleDeal.where(status: params[:status])) if params[:status]
    @bundle_deals = @bundle_deals.merge(BundleDeal.where(bundle_deal_type: params[:bundle_deal_type])) if params[:bundle_deal_type]
    @bundle_deals = @bundle_deals.merge(BundleDeal.search_by_title(params[:q])) if params[:q]

    if params[:start_date].present? && params[:due_date].present?
      start_date = Time.zone.parse(params[:start_date])
      due_date = Time.zone.parse(params[:due_date])
      start_of_start_date = start_date.beginning_of_day
      end_of_due_date = due_date.end_of_day

      @bundle_deals = @bundle_deals.merge(BundleDeal.where(start_time: start_of_start_date..end_of_due_date))
    end

    @bundle_deals
  end

  def validate_bundle_deal_params!
    start_time = Time.zone.parse(bundle_deal_params[:start_time])
    end_time = Time.zone.parse(bundle_deal_params[:end_time])
    if start_time.present? && start_time < Time.zone.now + MIN_START_TIME_OFFSET
      raise Mastodon::ValidationError, 'Vui lòng nhập thời gian bắt đầu sau ít nhất 1 giờ so với thời gian hiện tại.'
    elsif end_time.present? && end_time < start_time + MIN_START_TIME_OFFSET
      raise Mastodon::ValidationError, 'Chương trình phải kéo dài ít nhất là 1h kể từ khi bắt đầu'
    end

    if bundle_deal_params[:product_ids].present?
      page_ids = Product.where(id: bundle_deal_params[:product_ids]).pluck(:page_id).uniq
      unless page_ids.size == 1 && page_ids.first.to_s == bundle_deal_params[:page_id].to_s
        raise Mastodon::ValidationError, 'Sản phẩm không hợp lệ hoặc đã được thêm vào combo giảm giá khác'
      end
    end
  end
end
