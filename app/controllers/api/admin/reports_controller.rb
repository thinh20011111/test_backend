# frozen_string_literal: true

class Api::Admin::ReportsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :write, :'write:reports' }, only: [:create, :index]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_report, only: [:update]

  def index
    @reports = load_statuses.page(params[:page]).per(limit_param(20))
    @reports = cache_collection(@reports, Report)
    render json: @reports, adapter: :json, each_serializer: REST::ReportSerializer,
           root: 'data', meta: { total: load_statuses.count }
  end

  def update
    unless @report.report_status == 'pending'
      raise Mastodon::ValidationError, 'Báo cáo đã được xử lý'
    end
    @report.update!(report_status: params[:report_status], account_approve_id: current_account.id)
    @status = Status.find_by(id: @report.status_ids.first)
    if params[:report_status] == 'approved' && @status.present?
      if @status.post_type == 'moment'
        @status.account.account_stat&.decrement!(:moments_count)
      end
      @status.update!(post_category_id: 1)
      NotifyService.new.call(@status.account, :response_reported_status, @report)
      # time for tester
      HandleApprovedReportStatusWorker.perform_in(5.minutes, @report.id)
    end
    if params[:report_status] == 'lock_account'
      account = Account.find_by!(id: @status.account_id)
      account.update(suspended_at: Time.now.utc)
      UserRedisSearch.remove_status_by_entity(account)
      RemoveGorseStatusProducer.call({ entity_id: @status.account_id.to_s, entity_type: Account })
      Report.where(status_ids: @report.status_ids).destroy_all
    end

    render json: @report, serializer: REST::ReportSerializer
  end

  def rejected_multi_report_post
    unless params[:report_status] == 'rejected'
      raise Mastodon::ValidationError, 'Hành động chỉ dành cho từ chối'
    end
    if params[:report_ids].blank?
      raise Mastodon::ValidationError, 'Không xác định được báo cáo do không truyền giá trị report_ids'
    end

    reports = Report.where(id: params[:report_ids])
    if reports.where.not(report_status: 'pending').exists?
      raise Mastodon::ValidationError, 'Có báo cáo đã được xử lý'
    end

    reports.update(report_status: params[:report_status], account_approve_id: current_account.id)
    render json: reports, adapter: :json, each_serializer: REST::ReportSerializer
  end

  def destroy
    @report.destroy!
    render_empty_success
  end

  private

  def load_statuses
    cached_statuses
  end

  def cached_statuses
    @reports = Report.order(id: :desc)
    @reports = @reports.reorder(created_at: :desc) if params[:sort_by] == 'lastest'
    @reports = @reports.reorder(created_at: :asc) if params[:sort_by] == 'oldest'
    @reports = @reports.where(account_approve_id: params[:account_approve_id]) if params[:account_approve_id]
    @reports = @reports.merge(Report.where(report_category_id: params[:report_category_id])) if params[:report_category_id]

    @reports = @reports.merge(Report.where(report_status: params[:report_status])) if params[:report_status]
    @reports = @reports.merge(Report.where(account_id: params[:account_id])) if params[:account_id]
    @reports = @reports.merge(Report.where(target_account_id: params[:target_account_id])) if params[:target_account_id]
    @reports = @reports.merge(Report.where(status_ids: [params[:status_ids]])) if params[:status_ids]
    @reports = @reports.search_by_title(params[:comment]) if params[:comment]
    @reports
  end

  def set_report
    @report = Report.find_by!(id: params[:id])
  end
end
