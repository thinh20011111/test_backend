# frozen_string_literal: true

class Api::V1::Suggestions::RecruitController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }, only: [:show]
  before_action :require_user!, only: [:show]

  def show
    @recruits = load_recruits
    if params[:exclude_recruit_id].present?
      exclude_recruit_id = params[:exclude_recruit_id].to_i
      @recruits = @recruits.reject { |recruit| recruit.id == exclude_recruit_id }
    end
    render json: @recruits, each_serializer: REST::Recruit::ListRecruitSerializer,
           recruit_relationships: RecruitRelationshipsPresenter.new(@recruits.pluck(:id), current_account.id)
  end

  private

  def load_recruits
    cached_recruit_suggestion
  end

  def cached_recruit_suggestion
    cache_collection_paginated_by_id(
      recruit_suggestion[:data],
      Recruit,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset)
    )
  end

  def recruit_suggestion
    account_recruit_suggestion.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id],
      params[:offset]
    )
  end

  def account_recruit_suggestion
    RecruitSuggestion.new(current_account)
  end

  def pagination_params(core_params)
    params.slice(:local, :limit).permit(:local, :limit).merge(core_params)
  end
end
