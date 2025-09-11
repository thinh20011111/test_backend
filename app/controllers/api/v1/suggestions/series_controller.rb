# frozen_string_literal: true

class Api::V1::Suggestions::SeriesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }, only: [:show]
  before_action :require_user!, only: [:show]
  include Redisable

  def show
    @series = Series.includes(:status_series).where.not(status_series: { id: nil })
                    .distinct.order(id: :desc)
                    .where.not(id: SeriesFollow.where(account_id: current_account.id).select(:series_id))
                    .where.not(page_id: current_account.excluded_from_timeline_page_ids).limit(20)
    render json: @series,
           each_serializer: REST::SeriesSerializer
  end

  def series_friend_follow
    interaction_ids = redis.zrevrange("interactions:#{current_account.id}", 0, 40).map(&:to_i)
    @series = Series.includes(:series_follows).order(id: :desc).where.not(page_id: current_account.excluded_from_timeline_page_ids)
    .where(series_follows: {account_id: current_account.id})
    render json: @series,
           each_serializer: REST::SeriesSerializer
  end

  private

  def load_statuses
    cached_status_suggestion
  end

  def cached_status_suggestion
    cache_collection status_suggestion[:data], Status
  end

  def status_suggestion
    account_status_suggestion.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id]
    )
  end

  def account_status_suggestion
    WatchSuggestion.new(current_account)
  end

  def pagination_params(core_params)
    params.slice(:local, :limit).permit(:local, :limit).merge(core_params)
  end
end
