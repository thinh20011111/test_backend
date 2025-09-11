# frozen_string_literal: true

class Api::V1::Pages::ScheduledStatusesController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read, :'read:pages' }, only: [:show]
  before_action -> { doorkeeper_authorize! :write, :'write:pages' }, except: [:show]

  before_action :require_user!
  before_action :set_page
  before_action :scheduled_status, only: [:update, :destroy, :public]

  # after_action :insert_pagination_headers, only: :show

  def show
    authorize @page, :page_admin?
    @scheduled_statuses = load_scheduled_status
    render json: @scheduled_statuses, each_serializer: REST::ScheduledStatusSerializer
  end

  def update
    authorize @page, :page_admin?
    scheduled_status.update(scheduled_at: params[:scheduled_at])
    render json: @scheduled_status, serializer: REST::ScheduledStatusSerializer
  end

  def public
    authorize @page, :page_admin?
    PublishScheduledStatusWorker.new.perform(@scheduled_status.id)
    render_empty_success
  end

  def destroy
    authorize @page, :page_admin?
    @status = @scheduled_status.status
    authorize @status, :destroy?

    @status.discard
    RemovalWorker.perform_async(@status.id, redraft: true)
    @status.account.statuses_count = @status.account.statuses_count - 1
    @scheduled_status.destroy
    render_empty_success
  end

  private

  def scheduled_status
    @scheduled_status = ScheduledStatus.where("params ->> 'page_id' = '#{@page[:id]}'").find(params[:scheduled_status_id])
  end

  def set_page
    @page = Page.find(params[:page_id])
  end

  def load_scheduled_status
    ScheduledStatus.where("params ->> 'page_id' = '#{@page[:id]}'").paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id])
  end

  def pagination_max_id
    @requests.last.id
  end

  def pagination_since_id
    @accounts.first.id
  end

  def records_continue?
    @requests.size == limit_param(DEFAULT_ACCOUNTS_LIMIT)
  end

  def pagination_params(core_params)
    params.slice(:limit).permit(:limit).merge(core_params)
  end

  def unlimited?
    params[:limit] == '0'
  end

  def page_account_params
    params.permit(:role, :write_permissions)
  end
end
