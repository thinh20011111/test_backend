# frozen_string_literal: true

class Api::V1::Projects::ProjectReportsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :write, :'write:reports' }, only: [:create]
  before_action :require_user!

  override_rate_limit_headers :create, family: :reports

  def create
    project = Project.find(params[:project_id])

    @report = ProjectReportService.new.call(
      current_account,
      project,
      note: report_params[:note],
      report_category_id: report_params[:report_category_id]
    )

    render json: @report, serializer: REST::Project::ProjectReportSerializer
  end

  private

  def report_params
    params.permit(:note, :report_category_id)
  end
end
