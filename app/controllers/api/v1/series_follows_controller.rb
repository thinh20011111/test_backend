# frozen_string_literal: true

class Api::V1::SeriesFollowsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_series
  before_action :set_series_follower, only: [:destroy]

  def show
    @series_follower = list_follower
    render json: @series_follower, each_serializer: REST::SeriesFollowerSerializer
  end

  def create
    @series_follower = SeriesFollow.where(series_id: @series.id, account_id: current_account.id).first_or_initialize
    unless @series_follower.persisted?
      @series_follower.save
    end
    render_empty_success
  end

  def destroy
    @series_follower.destroy!
    render_empty_success 
  end

  private

  def set_series
    @series = Series.find_by!(id: params[:id])
  end

  def set_series_follower
    @series_follower = SeriesFollow.find_by!(series_id: @series.id, account_id: current_account.id)
  end

  def list_follower
    @series_follower = SeriesFollow.where(series_id: @series.id)
    @series_follower.order(id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end
end
