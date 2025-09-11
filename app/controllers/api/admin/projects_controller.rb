# frozen_string_literal: true

class Api::Admin::ProjectsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_project, only: [:show, :verify_respond, :update]

  def index
    @project = load_project.page(params[:page]).per(limit_param(20))
    @project = cache_collection(@project, Project)
    render json: @project, adapter: :json, each_serializer: REST::Project::ProjectSerializer,
           root: 'data', meta: { total: load_project.count },
           project_relationships: ProjectRelationshipsPresenter.new(@project.pluck(:id), current_account.id)
  end

  def show
    render json: @project, serializer: REST::Project::ProjectSerializer,
           project_relationships: ProjectRelationshipsPresenter.new([@project[:id]], current_account.id)
  end

  def verify_respond
    if current_account.user.moderator? || current_account.user.admin?
      ApplicationRecord.transaction do
        if @project.status == 'pending'
          if params[:status] == 'rejected'
            if params[:note].nil?
              render json: { message: 'error', error: true, reason: "Lý do từ chối không được để trống." }, status: 422
            else
              @project.update(status: 'rejected', note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id, approval_time: Time.zone.now, updated_at: Time.zone.now)
              render json: { message: 'verify_respond', type: params[:status], reason: params[:note] }
              @project.project_invitation_hosts.each do |invitation_host|
                target_account = invitation_host.target_account
                NotifyService.new.call(target_account, :rejected_project, @project)
              end
              NotifyService.new.call(@project.account, :rejected_project, @project)
            end
          elsif params[:status] == 'approved'
            @project.update(status: 'approved', from_account_id: current_account.id, account_approve_id: current_account.id, approval_time: Time.zone.now, updated_at: Time.zone.now)
            render_empty_success
            @project.project_invitation_hosts.each do |invitation_host|
              target_account = invitation_host.target_account
              NotifyService.new.call(target_account, :approved_project, @project)
            end
            NotifyService.new.call(@project.account, :approved_project, @project)
          end
        else
          render json: { message: 'error', error: true }, status: 422
        end
      end
    else
      render json: { message: 'error', error: true }, status: 422
    end
  end

  def update
    if current_account.user.admin? && @project.status == 'pending'
      User.find_by!(moderator: true, account_id: params[:moderator_id])
      @project.update!(moderator_id: params[:moderator_id])
      render json: @project, serializer: REST::Project::ProjectSerializer
    else
      raise Mastodon::ValidationError, 'Bạn không thể cập nhật'
    end
  end

  private

  def set_project
    @project = Project.find_by!(id: params[:id])
  end

  def load_project
    @project = Project.reorder(approval_time: :desc).where.not(status: 'locked')
    @project = @project.merge(Project.where(id: params[:project_id])) if params[:project_id]
    @project = @project.merge(Project.where(account_approve_id: params[:account_approve_id])) if params[:account_approve_id]
    if current_account.user.moderator?
      @project = @project.merge(Project.where(moderator_id: current_account.id))
    end
    @project = @project.reorder(created_at: :desc) if params[:sort_by] == 'lastest'
    @project = @project.reorder(created_at: :asc) if params[:sort_by] == 'oldest'

    @project = @project.merge(Project.where(status: params[:status])) if params[:status]
    @project = @project.merge(Project.search_by_title(params[:keyword])) if params[:keyword]
    @project = @project.merge(Project.where(category_id: params[:category_id])) if params[:category_id]

    if params[:time] == 'past'
      @project = @project.merge(Project.where(due_date: Time.zone.at(0)..Time.zone.now))
    elsif params[:time] == 'upcoming'
      @project = @project.merge(Project.where(start_date: Time.zone.now..DateTime::Infinity.new))
    elsif params[:time] == 'now'
      @project = @project.merge(Project.where(start_date: Time.zone.at(0)..Time.zone.now, due_date: Time.zone.now..DateTime::Infinity.new))
    end

    @project
  end
end
