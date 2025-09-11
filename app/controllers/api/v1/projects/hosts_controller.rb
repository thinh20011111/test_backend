# frozen_string_literal: true

class Api::V1::Projects::HostsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_project

  def show
    @accounts = load_accounts
    render json: @accounts, each_serializer: REST::Project::ProjectHostSerializer,
           page_relationships: PageRelationshipsPresenter.new(@accounts.pluck(:page_owner_id), current_account.id)
  end

  def destroy
    ProjectHost.where(account: current_account, project: @project).destroy_all
    render_empty_success
  end

  private

  def set_project
    @project = Project.find(params[:project_id])
  end

  def load_accounts
    project_hosts = @project.project_hosts.order(id: :desc)
    project_hosts.paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id])
  end
end
