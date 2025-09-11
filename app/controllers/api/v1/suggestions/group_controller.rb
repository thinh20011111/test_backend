# frozen_string_literal: true

class Api::V1::Suggestions::GroupController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }, only: [:show]
  before_action :require_user!, only: [:show]

  def show
    @groups = load_groups

    render json: @groups,
           each_serializer: REST::GroupSerializer,
           group_relationships: GroupRelationshipsPresenter.new(@groups.pluck(:id), current_user&.account_id)
  end

  private

  def load_groups
    cached_group_suggestion
  end

  def cached_group_suggestion
    result = cache_collection_post group_suggestion, Group, nil, 'group', current_account.id
    result = cache_collection_post group_suggestion, Group, nil, 'group', current_account.id if result.empty?
    result
  end

  def group_suggestion
    account_group_suggestion.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id]
    )
  end

  def account_group_suggestion
    GroupSuggestion.new(current_account)
  end

  def pagination_params(core_params)
    params.slice(:local, :limit).permit(:local, :limit).merge(core_params)
  end
end
