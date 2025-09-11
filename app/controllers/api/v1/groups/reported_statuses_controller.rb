# frozen_string_literal: true

class Api::V1::Groups::ReportedStatusesController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write, :'write:groups' }
  before_action :require_user!
  before_action :set_group
  before_action :set_status, only: [:create, :destroy, :destroy_status]
  before_action :set_statuses, only: [:show]

  def create
    authorize @status, :report_status?
    @reported_status = GroupReportedStatus.find_by(group: @group, status: @status)
    if @reported_status.nil?
      @reported_status = GroupReportedStatus.create!(group_reported_status_params.merge(account: current_account, group: @group))
      GroupNotificationReportedStatusWorker.perform_async(@reported_status.id)
    end
    render json: @reported_status, serializer: REST::ReportedStatusSerializer
  end

  def show
    authorize @group, :update_account?
    render json: @statuses, each_serializer: REST::ReportedStatusSerializer
  end

  def destroy_status
    @reported_status = GroupReportedStatus.find_by(group: @group, status: @status)
    authorize @status, :destroy?
    @status.discard
    RemovalWorker.perform_async(@status.id, redraft: true)
    @status.account.statuses_count = @status.account.statuses_count - 1
    if @reported_status
      @reported_status.destroy!
    end
    render_empty_success
  end

  def destroy
    authorize @status, :destroy?
    @reported_status = GroupReportedStatus.find_by(group: @group, status: @status)
    if @reported_status
      @reported_status.destroy!
    end
    render_empty_success
  end

  private

  def set_status
    @status = Status.find(params[:status_id])
  end

  def set_group
    @group = Group.find(params[:group_id])
  end

  def set_statuses
    @statuses = cached_group_reported_statuses
  end

  def cached_group_reported_statuses
    # abort group_reported_statuses.inspect
    cache_collection group_reported_statuses, GroupReportedStatus
  end

  def group_reported_statuses
    if current_account
      GroupReportedStatus.where(group_id: @group[:id])
    else
      []
      # page = [params[:page].to_i.abs, MIN_UNAUTHENTICATED_PAGES].min
      # SortingQueryBuilder.new.call(@sort_type, @group, page)
    end
  end

  def pagination_max_id
    @accounts.last.id
  end

  def pagination_since_id
    @accounts.first.id
  end

  def group_reported_status_params
    params.permit(:status_id, :category)
  end
end
