# frozen_string_literal: true

class Api::V1::Suggestions::FriendshipController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }, only: [:show]
  before_action :require_user!, only: [:show]

  def show
    @friendships = load_friendships.each_with_index.map do |friendship, key|
      friendship.score = friendship_suggestion[:scores][key]
      friendship
    end
    render json: @friendships, each_serializer: REST::Lightweight::AccountSerializer,
           account_relationships: AccountRelationshipsPresenter.new(@friendships.pluck(:id), current_account.id)
  end

  def destroy
    target_account = Account.find_by!(id: params[:account_id])
    SuggestionManager.instance.unpush_from_suggestion(account, target_account, 'friendship')
    render_empty_success
  end

  private

  def load_friendships
    cached_friendship_suggestion
  end

  def cached_friendship_suggestion
    cache_collection_paginated_by_id(
      friendship_suggestion[:data],
      Friendship,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id)
    )
  end

  def friendship_suggestion
    account_friendship_suggestion.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id]
    )
  end

  def account_friendship_suggestion
    FriendshipSuggestion.new(current_account)
  end

  def pagination_params(core_params)
    params.slice(:local, :limit).permit(:local, :limit).merge(core_params)
  end
end
