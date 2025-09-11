# frozen_string_literal: true

class Api::V1::Timelines::FriendController < Api::BaseController
  include SuggestionCommentFavouriteControllerConcern
  before_action -> { doorkeeper_authorize! :read, :'read:statuses' }, only: [:show]
  before_action :require_user!, only: [:show]
  after_action :insert_pagination_headers, unless: -> { @statuses.empty? }

  def show
    @statuses = load_statuses.each_with_index.map do |status, key|
      status.score = home_statuses[:scores][key]
      status
    end
    render json: @statuses,
           each_serializer: REST::StatusSerializer,
           page_relationships: PageRelationshipsPresenter.new(@statuses.pluck(:shared_page_id) + @statuses.pluck(:page_id).compact + @statuses.pluck(:page_owner_id).compact, current_account.id),
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_user&.account_id),
           account_relationships: AccountRelationshipsPresenter.new(@statuses.pluck(:account_id) + @statuses.pluck(:share_status_account_id), current_account.id),
           status: account_friend_feed.regenerating? ? 200 : 200,
           comments: suggestion_comments(@statuses.pluck(:id)),
           favourites: suggestion_favourites(@statuses.pluck(:id))
  end

  private

  def load_statuses
    cached_home_statuses
  end

  def cached_home_statuses
    cache_collection home_statuses[:statuses], Status
  end

  def home_statuses
    account_friend_feed.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id]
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

  def account_friend_feed
    FriendFeed.new(current_account)
  end

  def insert_pagination_headers
    set_pagination_headers(next_path, prev_path)
  end

  def pagination_params(core_params)
    params.slice(:local, :limit).permit(:local, :limit).merge(core_params)
  end

  def next_path
    api_v1_timelines_home_url pagination_params(max_id: pagination_max_id)
  end

  def prev_path
    api_v1_timelines_home_url pagination_params(min_id: pagination_since_id)
  end

  def pagination_max_id
    @statuses.last.id
  end

  def pagination_since_id
    @statuses.first.id
  end
end
