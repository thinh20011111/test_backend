# frozen_string_literal: true

class Api::V1::Timelines::MomentController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:statuses' }, only: [:show]
  before_action :require_user!, only: [:show]
  after_action :insert_pagination_headers, unless: -> { @statuses.empty? }

  def show
    @statuses = load_statuses.each_with_index.map do |status, key|
      status.score = home_statuses[:scores][key]
      status
    end

    render json: @statuses,
           each_serializer: REST::MomentSerializer,
           status_relationships: StatusRelationshipsPresenter.new(load_statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_user&.account_id),
           status: account_moments.regenerating? ? 206 : 200,
           account_relationships: AccountRelationshipsPresenter.new(@statuses.pluck(:account_id), current_user&.account_id),
           page_relationships: PageRelationshipsPresenter.new(@statuses.pluck(:page_id), current_user&.account_id)
  end

  private

  def load_statuses
    cached_home_statuses
  end

  def cached_home_statuses
    includes = [:status_stat,
                :status_tags,
                :tags,
                group: [],
                account: [:account_setting, avatar_media: [:frame]],
                page: [:avatar_media],
                media_attachments: [status_media: [:status_stat]]]

    cache_collection home_statuses[:statuses], Status, includes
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
    MomentFeed.new(current_account)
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
