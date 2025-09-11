# frozen_string_literal: true

class Api::V1::Suggestions::EventController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }, only: [:show]
  before_action :require_user!, only: [:show]

  def show
    @events = load_events.each_with_index.map do |status, key|
      status.score = event_suggestion[:scores][key]
      status
    end
    if params[:exclude_event_id].present?
      exclude_event_id = params[:exclude_event_id].to_i
      @events = @events.reject { |event| event.id == exclude_event_id }
    end
    render json: @events,
           each_serializer: REST::Event::ListEventSerializer,
           event_relationships: EventRelationshipsPresenter.new(@events.pluck(:id), current_user&.account_id)
  end

  private

  def load_events
    cached_event_suggestion
  end

  def cached_event_suggestion
    cache_collection_paginated_by_id(
      event_suggestion[:data],
      Event,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset)
    )
  end

  def event_suggestion
    account_event_suggestion.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id],
      params[:offset]
    )
  end

  def account_event_suggestion
    EventSuggestion.new(current_account)
  end

  def pagination_params(core_params)
    params.slice(:local, :limit).permit(:local, :limit).merge(core_params)
  end
end
