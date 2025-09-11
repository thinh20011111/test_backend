# frozen_string_literal: true

class Api::V1::Suggestions::ProjectController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }, only: [:show]
  before_action :require_user!, only: [:show]

  def show
    @projects = load_projects
    if params[:exclude_project_id].present?
      exclude_project_id = params[:exclude_project_id].to_i
      @projects = @projects.reject { |project| project.id == exclude_project_id }
    end
    render json: @projects, each_serializer: REST::ListProjectSerializer,
           project_relationships: ProjectRelationshipsPresenter.new(@projects.pluck(:id), current_account.id)
  end

  private

  def load_projects
    cached_project_suggestion
  end

  def cached_project_suggestion
    cache_collection_paginated_by_id(
      project_suggestion[:data],
      Project,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset)
    )
  end

  def project_suggestion
    account_project_suggestion.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id],
      params[:offset]
    )
  end

  def account_project_suggestion
    ProjectSuggestion.new(current_account)
  end

  def pagination_params(core_params)
    params.slice(:local, :limit).permit(:local, :limit).merge(core_params)
  end
end
