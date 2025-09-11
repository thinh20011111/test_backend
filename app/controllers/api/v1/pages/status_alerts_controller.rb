# frozen_string_literal: true

class Api::V1::Pages::StatusAlertsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write, :'write:pages' }
  before_action :require_user!
  before_action :set_page
  before_action :set_status, only: [:approve_request]

  def show
    authorize @page, :page_admin_or_staff?
    @statuses = @page.page_status_alerts.order(id: :desc).page(params[:page]).per(limit_param(DEFAULT_STATUSES_LIMIT))
    case params['entity']
    when 'status'
      @statuses = @statuses.where(comment_id: nil)
    when 'comment'
      @statuses = @statuses.where.not(comment_id: nil)
    end
    @statuses = cache_collection(@statuses, PageStatusAlert, [:status])
    render json: @statuses, adapter: :json, each_serializer: REST::Page::PageStatusAlertSerializer,
           root: 'data', meta: { total: @page.page_status_alerts.includes(:status).count }
  end

  def approve_request
    @status_alert = PageStatusAlert.find_by(page: @page, status: @status)
    if @status_alert.present?
      @status_alert.destroy!
    end
    authorize @status, :destroy?
    @status.discard
    RemovalWorker.perform_async(@status.id, redraft: true)
    @status.account.statuses_count = @status.account.statuses_count - 1

    @status.replies.each do |child1|
      child1.discard
      RemovalWorker.perform_async(@child1, redraft: true)
      child1.account.statuses_count = @status.account.statuses_count - 1
    end

    render_empty_success
  end

  def destroy
    authorize @page, :page_admin_or_staff?
    @comment = Comment.find(params[:comment_id])
    @status_alert = PageStatusAlert.find_by(page: @page, comment_id: @comment)
    if @status_alert.present?
      @status_alert.destroy!
      DestroyCommentService.new.call(@comment)
    end
    render_empty_success
  end

  private

  def set_status
    @status = Status.find(params[:status_id])
  end

  def set_page
    @page = Page.find(params[:page_id])
  end
end
