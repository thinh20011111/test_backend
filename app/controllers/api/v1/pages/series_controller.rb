# frozen_string_literal: true

class Api::V1::Pages::SeriesController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :read, :'read:lists' }
  before_action :require_user!
  before_action :set_page
  before_action :set_series, except: [:index, :create]

  def index
    @lists = load_series
    render json: @lists, each_serializer: REST::SeriesSerializer, with_statuses: truthy_param?(:with_statuses),
    series_relationships: SeriesRelationshipsPresenter.new(@lists.pluck(:id), current_account.id)
  end

  def create
    authorize @page, :page_admin_or_staff?
    @series = Series.create(series_params.merge(account: current_account, page: @page, visibility: :draft))
    render json: @series, serializer: REST::SeriesSerializer
  end

  def update
    authorize @page, :page_admin_or_staff?
    @series.update(series_params.merge(account: current_account, page: @page))
    render json: @series, serializer: REST::SeriesSerializer
  end

  def destroy
    authorize @page, :page_admin_or_staff?
    @series.destroy!
    render_empty_success
  end

  def remove_status
    authorize @page, :page_admin_or_staff?
    @statuses = @page.statuses.find(params[:status_ids])
    @status_series = StatusSeries.where(status: @statuses, series: @series)
    @status_series.destroy_all
    render_empty_success
  end

  def add_status
    authorize @page, :page_admin_or_staff?
    @statuses = @page.statuses.find(params[:status_ids])
    data = @statuses.map do |status|
      { status: status }
    end
    @status_series = @series.status_series.create!(data)
    render json: @status_series, each_serializer: REST::StatusSeriesSerializer
  end

  def reorder_status
    authorize @page, :page_admin_or_staff?
    @status = @page.statuses.find(params[:status_id])
    @status_series = StatusSeries.find_by!(status: @status, series: @series)
    @status_series.update(order: params[:order])
    render_empty_success
  end

  def statuses
    # authorize @page, :update?
    scope = @series.status_series.reorder(order: :desc).reorder(created_at: :desc)
    scope = scope.where(status: Status.search_by_text(params[:keyword])) if params[:keyword]
    @status_series = scope.page(params[:page]).per(limit_param(DEFAULT_STATUSES_LIMIT))
    render json: @status_series, each_serializer: REST::StatusSeriesSerializer
  end

  private

  def set_page
    @page = Page.find(params[:page_id])
  end

  def set_series
    @series = @page.series.find(params[:id])
  end

  def load_series
    @page.series.includes(:status_series).reorder('last_status_at DESC NULLS LAST').page(params[:page]).per(limit_param(10))
  end

  def series_params
    params.permit(:title, :description, :avatar, :banner)
  end
end
