# frozen_string_literal: true

class Api::V1::Timelines::GroupCollectionController < Api::BaseController
  include SuggestionCommentFavouriteControllerConcern
  before_action :require_user!

  def show
    # @statuses = load_statuses.each_with_index.map do |status, key|
    #   status.score = home_statuses[:scores][key]
    #   status
    # end
    @statuses = load_statuses
    render json: @statuses,
           each_serializer: REST::StatusSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_user&.account_id),
           status: account_group_feed.regenerating? ? 206 : 200,
           comments: suggestion_comments(@statuses.pluck(:id)),
           favourites: suggestion_favourites(@statuses.pluck(:id)),
           group_relationships: GroupRelationshipsPresenter.new(@statuses.pluck(:shared_group_id) + @statuses.pluck(:group_id), current_account.id)
  end

  private

  def pagination_params(core_params)
    params.slice(:limit).permit(:limit).merge(core_params)
  end

  def load_statuses
    cached_home_statuses
  end

  def cached_home_statuses
    result = cache_collection_post home_statuses, Status, nil, 'group_feed', current_account.id
    result = cache_collection_post home_statuses, Status, nil, 'group_feed', current_account.id if result.empty?
    result
  end

  def home_statuses
    account_group_feed.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id],
      params[:feed_key]
    )
  end

  def home_comment_statuses
    account_home_comment.get(
      limit_param(500)
    )
  end

  def home_favourite_statuses
    account_favourite_feed.get(
      limit_param(500)
    )
  end

  def account_group_feed
    GroupFeed.new(current_account)
  end
end
