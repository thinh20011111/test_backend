# frozen_string_literal: true

class Api::V1::SearchHistoriesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :follow, :'read:blocks' }
  before_action :require_user!

  def index
    render json: load_histories, each_serializer: REST::SearchHistorySerializer,
           account_relationships: AccountRelationshipsPresenter.new(load_histories.pluck(:entity_id), current_account.id),
           page_relationships: PageRelationshipsPresenter.new(load_histories.pluck(:entity_id), current_account.id),
           group_relationships: GroupRelationshipsPresenter.new(load_histories.pluck(:entity_id), current_account.id)
  end

  def create
    @history = current_account.search_histories.where(histories_params).first_or_initialize
    if @history.persisted?
      @history.update(updated_at: Time.now.utc)
    else

      @history.save!
    end
    render json: @history, serializer: REST::SearchHistorySerializer
  end

  def destroy
    @history = current_account.search_histories.find(params[:id])
    @history.destroy!
    render_empty_success
  end

  def destroy_all
    current_account.search_histories.destroy_all
    render_empty_success
  end

  private

  def load_histories
    scope = current_account.search_histories.reorder(updated_at: :desc)
    scope = scope.merge(SearchHistory.where(entity_type: params[:entity_type])) if truthy_param?(:entity_type)
    scope = scope.merge(SearchHistory.where(search_type: params[:search_type])) if params[:search_type].present?
    if truthy_param?(:global)
      scope = scope.where.not(entity_type: %w(Product Music Playlist), search_type: 'moment').or(scope.where(entity_type: nil, entity_id: nil))
    end
    cache_collection(scope.page(params[:page]).per(limit_param(20)), SearchHistory)
  end

  def histories_params
    params.permit(:keyword, :entity_id, :entity_type, :search_type)
  end
end
