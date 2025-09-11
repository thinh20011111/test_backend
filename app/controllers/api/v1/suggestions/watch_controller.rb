# frozen_string_literal: true

class Api::V1::Suggestions::WatchController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }, only: [:show]
  before_action :require_user!, only: [:show]

  def show
    @statuses = load_statuses
    if @statuses.present?
      @statuses.each_with_index do |item, index|
        item.suggested_by = @statuses[index][:source] if @statuses[index].present?
      end
    end
    @statuses = load_statuses
    WatchHistoryProducer.call({ account_id: current_account.id, statuses: @statuses, action_type: 'impression', category: 'watch' }) if @statuses.present?
    render json: @statuses,
           each_serializer: REST::MomentSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_user&.account_id),
           page_relationships: PageRelationshipsPresenter.new(@statuses.pluck(:page_id), current_account.id),
           account_relationships: AccountRelationshipsPresenter.new(@statuses.pluck(:account_id), current_account.id)
  end

  private

  def load_statuses
    cached_status_suggestion
  end

  def cached_status_suggestion
    includes = [:status_stat,
                :status_tags,
                :tags,
                account: [:account_setting, avatar_media: [:frame]],
                page: [:avatar_media],
                media_attachments: [status_media: [:status_stat]]]
    result = cache_collection_post status_suggestion.pluck(:id), Status, includes, 'watch_feed', current_account.id
    if result.empty?
      suggestion = status_suggestion
      result = cache_collection_post status_suggestion.pluck(:id), Status, includes, 'moment_feed', current_account.id
    end

    if suggestion.present?
      result.each_with_index do |item, index|
        item.suggested_by = suggestion[index][:source] if suggestion[index].present?
      end
    end

    result
  end

  def status_suggestion
    account_status_suggestion.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id],
      0,
      params[:feed_key]
    )
  end

  def account_status_suggestion
    WatchSuggestion.new(current_account)
  end

  def pagination_params(core_params)
    params.slice(:local, :limit).permit(:local, :limit).merge(core_params)
  end
end
