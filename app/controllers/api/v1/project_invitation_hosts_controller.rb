# frozen_string_literal: true

class Api::V1::ProjectInvitationHostsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }

  def show
    @projects = load_projects.reorder(project_id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :project_id
    )

    render json: @projects, adapter: :json, each_serializer: REST::Project::ProjectInvitationHostSerializer, root: 'data', meta: { total: load_projects.count },
           project_relationships: ProjectRelationshipsPresenter.new(@projects.pluck(:project_id), current_account.id)
  end

  private

  def load_projects
    ProjectInvitationHost.where(target_account_id: current_account.id, status: :pending)
                         .where.not(account_id: current_account.excluded_from_timeline_account_ids)
                         .where.not(project_id: Project.where(page_owner_id: current_account.excluded_from_timeline_page_ids).select(:id))
  end
end
