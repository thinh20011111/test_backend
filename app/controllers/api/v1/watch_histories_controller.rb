# frozen_string_literal: true

class Api::V1::WatchHistoriesController < Api::BaseController
  include Authorization
  include Redisable
  before_action -> { doorkeeper_authorize! :read, :'read:lists' }
  before_action :require_user!
  before_action :set_history, only: [:destroy]

  def index
    @watch_histories = load_watch_histories
    @watch_histories = cache_collection(@watch_histories, WatchHistory)
    render json: @watch_histories, each_serializer: REST::WatchHistorySerializer
  end

  def create
    if params['status_ids'].nil?
      raise Mastodon::ValidationError, 'status_ids không được để trống'
    end

    unless WatchHistory.action_types.values.include?(params[:action_type])
      raise Mastodon::ValidationError, 'Invalid action_type'
    end

    if params['status_ids'].present?
      params['status_ids'].each do |status_id|
        StatusStat.where(status_id: status_id).first_or_create
      end
      action_type = params[:action_type]

      columns = []
      columns << "#{action_type} = #{action_type} + 1" unless %w(people_reached impressions).include?(action_type)
      columns << 'people_reached = people_reached + 1'
      columns << 'impressions = impressions + 1'
      columns << "updated_at = '#{Time.now.utc}'"
      StatusStat.where(status_id: params['status_ids']).update_all(columns.join(', '))

    end

    render_empty_success
  end

  def destroy
    @history.destroy!
    render_empty_success
  end

  def destroy_all
    current_account.watch_histories.destroy_all
    render_empty_success
  end

  private

  def load_watch_histories
    scope = current_account.watch_histories.reorder(updated_at: :desc)
    scope = scope.where(action_type: params[:action_type]) if params[:action_type]
    scope = scope.merge(WatchHistory.includes(:status).where(status: { post_type: params[:post_type] })) if params[:post_type]
    scope.page(params[:page]).per(limit_param(DEFAULT_STATUSES_LIMIT))
  end

  def set_history
    @history = current_account.watch_histories.find(params[:id])
  end

  def history_params
    params.permit(:status_ids, :action_type)
  end
end
