# frozen_string_literal: true

class Api::V1::Projects::InvitationHostsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }

  before_action :require_user!
  before_action :set_project
  before_action :set_target_account, only: [:create]

  def invitations_respond
    ApplicationRecord.transaction do
      if params[:status] == 'rejected'
        @project_invitation = ProjectInvitationHost.find_by(project: @project, target_account: current_account)
        if @project_invitation.nil?
          render json: { message: 'Lời mời đã hết hạn' }
          return
        else
          ProjectInvitationHost.where(project: @project, target_account: current_account, status: :pending).update(status: params[:status])
          render json: { message: 'ok', type: params[:status] }
        end
      else
        params[:status] == 'approved'
        @projects_host = ProjectHost.where(project_id: @project.id, account_id: current_account.id).first
        @project_invitation = ProjectInvitationHost.find_by(project: @project, target_account: current_account)
        if @project_invitation.nil?
          render json: { message: 'Lời mời đã hết hạn' }
          return
        else
          if @projects_host.nil?
            @projects_host = ProjectHost.where(project: @project, account: current_account).first_or_create!
          end
          ProjectInvitationHost.where(project: @project, target_account: current_account, status: :pending).update(status: 'approved')
          LocalNotificationWorker.perform_async(@project_invitation.account_id, @project_invitation.id, @project_invitation.class.name, :accept_project_invitation_host)
          LocalNotificationProducer.call({ receiver_account_id: @project_invitation.account_id, activity_id: @project_invitation.id, activity_class_name: @project_invitation.class.name, type: :accept_project_invitation_host })
          render_empty_success
        end
      end
    end
  end

  def show
    @invitation = load_project_invitation_hosts.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
    render json: @invitation, each_serializer: REST::Project::ProjectInvitationHostSerializer, root: 'data', meta: { total: load_project_invitation_hosts.count }
  end

  private

  def set_project
    @project = Project.find(params[:project_id])
  end

  def load_project_invitation_hosts
    scope = @project.project_invitation_hosts.includes([:target_account]).reorder(id: :desc)
    scope = scope.where(status: params[:status]) if params[:status]
    scope
  end
end
