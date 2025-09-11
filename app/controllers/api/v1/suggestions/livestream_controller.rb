# frozen_string_literal: true

class Api::V1::Suggestions::LivestreamController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }, only: [:show]
  before_action :require_user!, only: [:show]

  def top_livestream
    @statuses = Status.joins(:status_stat)
                      .includes(:active_mentions, :tags, :status_tags, :group, :page, media_attachments: [:frame, status_media: [:status_stat]], account: [:avatar_media])
                      .where(post_type: :livestream, processing: :done).reorder('status_stats.viewers DESC').order(id: :desc).limit(10)
    data = @statuses.to_a
    render json: @statuses,
           each_serializer: REST::LivestreamSerializer,
           status_relationships: StatusRelationshipsPresenter.new(data.pluck(:id), current_user&.account_id),
           page_relationships: PageRelationshipsPresenter.new(data.pluck(:page_id), current_account.id),
           account_relationships: AccountRelationshipsPresenter.new(data.pluck(:account_id), current_account.id)
  end

  def show
    @statuses = load_statuses

    render json: @statuses,
           each_serializer: REST::LivestreamSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id), current_user&.account_id),
           page_relationships: PageRelationshipsPresenter.new(@statuses.pluck(:page_id), current_account.id),
           account_relationships: AccountRelationshipsPresenter.new(@statuses.pluck(:account_id), current_account.id)
  end


  private

  def load_statuses
    cached_status_suggestion
  end

  def cached_status_suggestion
    cache_collection status_suggestion[:data], Status
  end

  def status_suggestion
    account_status_suggestion.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id]
    )
  end

  def account_status_suggestion
    LivestreamSuggestion.new(current_account, params[:livestream_type].to_sym)
  end

  def pagination_params(core_params)
    params.slice(:local, :limit).permit(:local, :limit).merge(core_params)
  end
end
