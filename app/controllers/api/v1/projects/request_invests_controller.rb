# frozen_string_literal: true

class Api::V1::Projects::RequestInvestsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :set_project

  def create
    render json: { message: 'Dự án chưa được phê duyệt', error: true }, status: 422 if @project.status != 'approved'
    ProjectRequestInvest.create!(request_params.merge(account: current_account, project: @project, status: :pending))
    render_empty_success
  end

  private
  
  def request_params
    params.permit(:name, :company, :address, :email, :phone_number, :amount, :share)
  end

  def set_project
    @project = Project.find_by!(id: params[:project_id])
  end
end
