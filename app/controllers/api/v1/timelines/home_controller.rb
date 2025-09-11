# frozen_string_literal: true

class Api::V1::Timelines::HomeController < Api::BaseController
  include SuggestionCommentFavouriteControllerConcern
  before_action -> { doorkeeper_authorize! :read, :'read:statuses' }, only: [:show]
  before_action :require_user!, only: [:show]

  def show
    @statuses = load_statuses
    WatchHistoryProducer.call({ account_id: current_account.id, statuses: @statuses, action_type: 'impression', category: 'home' }) if @statuses.present?

    render json: @statuses,
           each_serializer: REST::StatusSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_account.id),
           page_relationships: PageRelationshipsPresenter.new(@statuses.pluck(:page_id) + @statuses.pluck(:share_status_page_id).compact, current_account.id),
           group_relationships: GroupRelationshipsPresenter.new(@statuses.pluck(:group_id).compact, current_account.id),
           event_relationships: EventRelationshipsPresenter.new(@statuses.pluck(:shared_event_id).compact, current_account.id),
           project_relationships: ProjectRelationshipsPresenter.new(@statuses.pluck(:shared_project_id).compact, current_account.id),
           recruit_relationships: RecruitRelationshipsPresenter.new(@statuses.pluck(:shared_recruit_id).compact, current_account.id),
           account_relationships: AccountRelationshipsPresenter.new(@statuses.pluck(:account_id) + @statuses.pluck(:share_status_account_id).compact, current_account.id),
           comments: suggestion_comments(@statuses.pluck(:id)),
           favourites: suggestion_favourites(@statuses.pluck(:id))
  end

  private

  def load_statuses
    cached_home_statuses
  end

  def cached_home_statuses
    suggestion = home_statuses
    result = cache_collection_post suggestion.pluck(:id), Status, nil, 'feed', current_account.id
    if result.empty?
      suggestion = home_statuses
      result = cache_collection_post suggestion.pluck(:id), Status, nil, 'feed', current_account.id
    end

    if suggestion.present?
      result.each_with_index do |item, index|
        item.suggested_by = suggestion[index][:source] if suggestion[index].present?
      end
    end

    result
  end

  def home_statuses
    account_home_feed.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      nil,
      params[:since_id],
      params[:min_id],
      params[:feed_key]
    )
  end

  def account_home_feed
    HomeFeed.new(current_account)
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
