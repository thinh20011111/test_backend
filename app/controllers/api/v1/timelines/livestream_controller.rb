# frozen_string_literal: true

class Api::V1::Timelines::LivestreamController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:statuses' }, only: [:show]
  before_action :require_user!, only: [:show]

  def show
    @statuses = load_statuses

    render json: @statuses,
           each_serializer: REST::LivestreamSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_user&.account_id),
           account_relationships: AccountRelationshipsPresenter.new(@statuses.pluck(:account_id), current_user&.account_id),
           page_relationships: PageRelationshipsPresenter.new(@statuses.pluck(:page_id), current_user&.account_id)
  end

  private

  def load_statuses
    cached_home_statuses
  end

  def cached_home_statuses
    cache_collection home_statuses[:statuses], Status
  end

  def home_statuses
    account_moments.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id]
    )
  end

  def account_moments
    LivestreamFeed.new(current_account)
  end
end
