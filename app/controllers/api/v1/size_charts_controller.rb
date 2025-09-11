# frozen_string_literal: true
class Api::V1::SizeChartsController < Api::BaseController
  include Authorization
  include RoutingHelper
  before_action :require_user!
  before_action :set_size_chart, only: [:show, :update, :destroy]

  def index
    @list_size_chart = cache_collection_paginated_by_id(load_size_charts,
                                                        SizeChart,
                                                        limit_param(DEFAULT_STATUSES_LIMIT),
                                                        params_slice(:max_id, :since_id, :min_id, :offset))
    render json: @list_size_chart, adapter: :json, each_serializer: REST::Marketplace::SizeChartSerializer,
           root: 'data', meta: { total: load_size_charts.count }
  end

  def show
    @size_chart = SizeChart.find_by!(id: params[:id])
    render json: @size_chart, serializer: REST::Marketplace::DetailsSizeChartSerializer
  end

  def create
    @page = Page.find_by!(id: size_chart_params[:size_chart][:page_id])
    authorize @page, :update?

    validate_size_chart_params!
    ActiveRecord::Base.transaction do
      @size_charts = SizeChart.create!(size_chart_params[:size_chart].except(:product_ids).merge(account_id: current_account.id,
                                                                                                 size_chart_informations_attributes: size_chart_params[:size_chart_informations_attributes]))

      Product.where(id: size_chart_params[:size_chart][:product_ids]).update_all(size_chart_id: @size_charts.id)
    end
    render json: @size_charts, serializer: REST::Marketplace::SizeChartSerializer
  end

  def update
    authorize @size_chart.page, :update?
    validate_size_chart_params!
    ActiveRecord::Base.transaction do
      SizeChartInformation.where(size_chart_id: @size_chart.id).destroy_all

      update_data_convert = {
        "title": update_size_chart_params[:size_chart][:title],
        "measurements_unit": update_size_chart_params[:size_chart][:measurements_unit],
        "measurement_ids": update_size_chart_params[:size_chart][:measurement_ids],
        "product_ids": update_size_chart_params[:size_chart][:product_ids],
        "size_chart_informations_attributes": update_size_chart_params[:size_chart_informations_attributes],
      }

      @size_chart.update!(update_data_convert)

      Product.where(size_chart_id: @size_chart.id)
             .where.not(id: update_size_chart_params[:size_chart][:product_ids])
             .update_all(size_chart_id: nil)
      Product.where(id: update_size_chart_params[:size_chart][:product_ids]).update_all(size_chart_id: @size_chart.id)
    end
    render json: @size_chart, serializer: REST::Marketplace::SizeChartSerializer
  end

  def destroy
    authorize @size_chart.page, :destroy?
    @size_chart.products&.update_all(size_chart_id: nil)
    @size_chart.destroy!
    render_empty_success
  end

  def size_chart_category
    @size_chart_categories = cache_collection_paginated_by_id(SizeChartCategory.all,
                                                              SizeChartCategory,
                                                              limit_param(DEFAULT_STATUSES_LIMIT),
                                                              params_slice(:max_id, :since_id, :min_id, :offset))

    render json: @size_chart_categories, each_serializer: REST::Marketplace::SizeChartCategorySerializer
  end

  private

  def size_chart_params
    params.permit(
      size_chart: [
        :page_id,
        :title,
        :size_chart_category_id,
        :measurements_unit,
        measurement_ids: [],
        product_ids: [],
      ],
      size_chart_informations_attributes: [
        :id,
        :measurement_id,
        :value,
        :line,
      ]
    )
  end

  def update_size_chart_params
    params.permit(
      size_chart: [
        :title,
        :measurements_unit,
        measurement_ids: [],
        product_ids: [],
      ],
      size_chart_informations_attributes: [
        :id,
        :measurement_id,
        :value,
        :line,
        :_destroy,
      ]
    )
  end

  def set_size_chart
    @size_chart = SizeChart.find_by!(id: params[:id])
  end

  def load_size_charts
    cached_size_charts
  end

  def cached_size_charts
    @size_charts = SizeChart.order(id: :desc)
    @size_charts = @size_charts.merge(SizeChart.where(page_id: params[:page_id])) if params[:page_id]
    @size_charts = @size_charts.merge(SizeChart.where(size_chart_category_id: params[:size_chart_category_id])) if params[:size_chart_category_id]
    @size_charts = @size_charts.merge(SizeChart.search_by_title(params[:q])) if params[:q]
    @size_charts
  end

  def validate_size_chart_params!
    products = if @size_chart.present?
                 Product.where(id: size_chart_params[:size_chart][:product_ids]).where.not(size_chart_id: @size_chart.id).select(:page_id, :size_chart_id)
               else
                 Product.where(id: size_chart_params[:size_chart][:product_ids]).select(:page_id, :size_chart_id)
               end

    page_ids = products.pluck(:page_id).uniq
    size_chart_ids = products.pluck(:size_chart_id).compact

    if products.present? && (page_ids.size != 1 || page_ids.first.to_s != size_chart_params[:size_chart][:page_id].to_s || size_chart_ids.present?)
      raise Mastodon::ValidationError, 'Sản phẩm không hợp lệ hoặc đã có bảng quy đổi kích cỡ'
    end

    measurement_ids = size_chart_params[:size_chart_informations_attributes].pluck(:measurement_id).uniq.sort
    list_measurement_ids = measurement_ids.map(&:to_i)

    size_chart_category_id = if @size_chart.present?
                               @size_chart.size_chart_category_id
                             else
                               size_chart_params[:size_chart][:size_chart_category_id]
                             end

    array_measurement_ids = Measurement.where(size_chart_category_id: size_chart_category_id).pluck(:id).sort

    check_measurement = list_measurement_ids.all? { |element| array_measurement_ids.include?(element) }

    unless measurement_ids == size_chart_params[:size_chart][:measurement_ids].sort && check_measurement
      raise Mastodon::ValidationError, 'Measurement không hợp lệ'
    end
  end
end
