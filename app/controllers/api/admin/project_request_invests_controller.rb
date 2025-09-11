# frozen_string_literal: true

class Api::Admin::ProjectRequestInvestsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_project_request_invest, only: [:show, :verify_respond, :update]

  def index
    @project_request_invests = load_project_request_invest.page(params[:page]).per(limit_param(20))
    @project_request_invests = cache_collection(@project_request_invests, ProjectRequestInvest)
    render json: @project_request_invests, adapter: :json, each_serializer: REST::Project::ProjectRequestInvestSerializer,
           root: 'data', meta: { total: load_project_request_invest.count },
           project_relationships: ProjectRelationshipsPresenter.new(@project_request_invests.pluck(:project_id), current_account.id)
  end

  def show
    render json: @project_request_invest, serializer: REST::Project::ProjectRequestInvestSerializer,
           project_relationships: ProjectRelationshipsPresenter.new([@project_request_invest[:project_id]], current_account.id)
  end

  def verify_respond
    if current_account.user.moderator? || current_account.user.admin?
      ApplicationRecord.transaction do
        if @project_request_invest.status == 'pending'
          if params[:status] == 'rejected'
            if params[:note].nil?
              render json: { message: 'error', error: true, reason: "Lý do từ chối không được để trống." }, status: 422
            else
              @project_request_invest.update(status: 'rejected', account_approve_id: current_account.id)
              render json: { message: 'verify_respond', type: params[:status] }
            end
          elsif params[:status] == 'approved'
            @project_request_invest.update(status: 'approved', account_approve_id: current_account.id)
            render_empty_success
          end
        else
          render json: { message: 'error', error: true }, status: 422
        end
      end
    else
      render json: { message: 'error', error: true }, status: 422
    end
  end

  private

  def set_project_request_invest
    @project_request_invest = ProjectRequestInvest.find_by!(id: params[:id])
  end

  def load_project_request_invest
    @project_request_invests = ProjectRequestInvest.reorder(id: :desc)
    @project_request_invests = @project_request_invests.reorder(created_at: :desc) if params[:sort_by] == 'lastest'
    @project_request_invests = @project_request_invests.reorder(created_at: :asc) if params[:sort_by] == 'oldest'
    @project_request_invests = @project_request_invests.merge(ProjectRequestInvest.where(account_approve_id: params[:account_approve_id])) if params[:account_approve_id]
    @project_request_invests = @project_request_invests.merge(ProjectRequestInvest.where(id: params[:id_request_invests])) if params[:id_request_invests]
    @project_request_invests = @project_request_invests.merge(ProjectRequestInvest.where(status: params[:status])) if params[:status]
    @project_request_invests = @project_request_invests.merge(ProjectRequestInvest.search_by_title(params[:user_name])) if params[:user_name]
    @project_request_invests = @project_request_invests.joins(:project).merge(Project.search_by_title(params[:name_project])) if params[:name_project]
    @project_request_invests = @project_request_invests.merge(ProjectRequestInvest.where(company: params[:company])) if params[:company]
    @project_request_invests = @project_request_invests.merge(ProjectRequestInvest.where(email: params[:email])) if params[:email]
    @project_request_invests = @project_request_invests.merge(ProjectRequestInvest.where(phone_number: params[:phone_number])) if params[:phone_number]
    @project_request_invests
  end
end
