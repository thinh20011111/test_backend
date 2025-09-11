# frozen_string_literal: true

class Api::V1::Projects::ProjectFollowersController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_project
  before_action :set_project_follower, only: [:destroy]

  def show
    @project_follower = list_follower
    render json: @project_follower, each_serializer: REST::Project::ProjectFollowerSerializer
  end

  def create
    @project_follower = ProjectFollower.where(project_id: @project.id, account_id: current_account.id).first_or_initialize
    unless @project_follower.persisted?
      @project_follower.save
    end
    @project_invitation = ProjectInvitation.find_by(project: @project, target_account: current_account, status: :pending)
    if @project_invitation.present?
      @project_invitation.update(status: :approved)
      # LocalNotificationWorker.perform_async(@project_invitation.account_id, @project_invitation.id, @project_invitation.class.name, :accept_project_invitation)
      LocalNotificationProducer.call({ receiver_account_id: @project_invitation.account_id, activity_id: @project_invitation.id, activity_class_name: @project_invitation.class.name, type: :accept_project_invitation })
    end
    render_empty_success
  end

  def destroy
    @project_follower.destroy!
    render_empty_success
  end

  private

  def set_project
    @project = Project.find_by!(id: params[:project_id])
  end

  def set_project_follower
    @project_follower = ProjectFollower.find_by!(project_id: @project.id, account_id: current_account.id)
  end

  def list_follower
    @project_follower = ProjectFollower.where(project_id: @project.id)
    @project_follower.order(id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end
end
