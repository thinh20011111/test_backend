# frozen_string_literal: true

class Api::V1::HistoryController < Api::BaseController
  before_action -> { doorkeeper_authorize! :follow, :'read:blocks' }
  before_action :require_user!
  
  def history_reactions
    scope = Favourite.where(account_id: current_account.id).order(id: :desc)
    scope = filter_by_date(scope)
    @history = scope.page(params[:page]).per(limit_param(DEFAULT_STATUSES_LIMIT))
    render json: @history, each_serializer: REST::History::FavouriteSerializer
  end

  def history_profiles
    
  end

  def history_groups
    scope = Status.where(account_id: current_account.id).order(id: :desc)
    scope = filter_by_date(scope)
    @history = scope.page(params[:page]).per(limit_param(DEFAULT_STATUSES_LIMIT))
    render json: @history, each_serializer: REST::History::FavouriteSerializer
  end

  private
  def filter_by_date(scope)
    if params[:start_date].present?
      start_date = Date.parse(params[:start_date])
      scope = scope.where('created_at >= ?', start_date.beginning_of_day)
    end

    if params[:end_date].present?
      end_date = Date.parse(params[:end_date])
      scope = scope.where('created_at <= ?', end_date.end_of_day)
    end
    scope
  end
end
