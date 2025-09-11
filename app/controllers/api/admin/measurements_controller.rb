# frozen_string_literal: true
class Api::Admin::MeasurementsController < Api::BaseController
  include Authorization
  include RoutingHelper
  before_action :require_user!
  before_action :check_staff!, except: [:show, :index]
  before_action :set_measurement, only: [:show, :update]

  def index
    @list_measurement = cache_collection_paginated_by_id(load_measurements,
                                                         Measurement,
                                                         limit_param(DEFAULT_STATUSES_LIMIT),
                                                         params_slice(:max_id, :since_id, :min_id, :offset))
    render json: @list_measurement, adapter: :json, each_serializer: REST::Marketplace::MeasurementSerializer,
           root: 'data', meta: { total: load_measurements.count }
  end

  def show
    render json: @measurement, serializer: REST::Marketplace::MeasurementSerializer
  end

  def create
    @measurement = Measurement.create!(measurement_params)
    render json: @measurement, serializer: REST::Marketplace::MeasurementSerializer
  end

  def update
    @measurement.update!(measurement_params)
    render json: @measurement, serializer: REST::Marketplace::MeasurementSerializer
  end

  def destroy
    @measurement.destroy!
    render_empty_success
  end

  private

  def measurement_params
    params.permit(:title, :code, :measurement_type, values: [])
  end

  def set_measurement
    @measurement = Measurement.find_by(id: params[:id])
  end

  def load_measurements
    cached_measurements
  end

  def cached_measurements
    @measurements = Measurement.order(id: :desc)
    @measurements = @measurements.merge(Measurement.where(measurement_type: params[:measurement_type])) if params[:measurement_type]
    @measurements = @measurements.merge(Measurement.where(size_chart_category_id: params[:size_chart_category_id])) if params[:size_chart_category_id]
    @measurements = @measurements.merge(Measurement.search_by_title(params[:q])) if params[:q]
    @measurements
  end
end
