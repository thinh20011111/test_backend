# frozen_string_literal: true

class Api::V1::ReportsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :write, :'write:reports' }, only: [:create]
  before_action :require_user!

  def create
    Status.where(id: reported_status_ids).update_all('count_report = count_report + 1')
    @report = ReportService.new.call(
      current_account,
      reported_account,
      status_ids: reported_status_ids,
      comment: report_params[:comment],
      forward: report_params[:forward],
      category: report_params[:category],
      report_category_id: report_params[:report_category_id]
    )

    render json: @report, serializer: REST::ReportSerializer
  end

  private

  def load_statuses
    @reports = Report.order(id: :desc)
    @reports = @reports.merge(Report.where(report_category_id: params[:report_category_id])) if params[:report_category_id]
    @reports = @reports.merge(Report.where(report_status: params[:report_status])) if params[:report_status]
    @reports = @reports.search_by_title(params[:comment]) if params[:comment]
    @reports.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end

  def reported_status_ids
    reported_account.statuses.with_discarded.find(status_ids).pluck(:id)
  end

  def status_ids
    Array(report_params[:status_ids])
  end

  def reported_account
    Account.find(report_params[:account_id])
  end

  def report_params
    params.permit(:account_id, :comment, :forward, :category, :report_category_id, status_ids: [])
  end
end
