# frozen_string_literal: true

class Api::V1::Groups::PendingStatusesController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read, :'read:groups' }, only: [:show]
  before_action -> { doorkeeper_authorize! :write, :'write:groups' }, except: [:show]

  before_action :require_user!
  before_action :set_group
  before_action :set_statuses

  def show
    authorize @group, :approve_status?
    count = group_pending_statuses.count
    render json: @statuses, adapter: :json, each_serializer: REST::PendingStatusSerializer,
           account_relationships: AccountRelationshipsPresenter.new(@statuses.pluck(:account_id), current_account.id),
           root: 'data', meta: { total: count }
  end

  def update
    authorize @group, :approve_status?
    @status = Status.find(params[:status_id])
    if pending_status_params[:visibility] == 'public' && @status.pending_visibility?
      @status = EditStatusService.new.call(@status, visibility: pending_status_params[:visibility], note: pending_status_params[:note], params: pending_status_params, backdated_time: Time.zone.now)
      GroupActivityLog.create!(account: @current_account, group: @group, description: "[#{current_user.account_id}] đã phê duyệt một [#{@status.id}] đang chờ xử lý bởi [#{@status.account.id}]",
        payload: pending_status_params, url: request.original_url, activity_type: 'content_moderation', entity_id: @status.id, entity_type: 'post', partner: @status.account)
      NotifyService.new.call(@status.account, :approved_group_status, @group)
      TextClassificationWorker.perform_async(@status_id)
    elsif pending_status_params[:visibility] == 'rejected' && @status.pending_visibility?
      @status = EditStatusService.new.call(@status, visibility: pending_status_params[:visibility], note: pending_status_params[:note], params: pending_status_params)
      GroupActivityLog.create!(account: @current_account, group: @group, description: "[#{current_user.account_id}] đã từ chối phê duyệt một [#{@status.id}] đang chờ xử lý bởi [#{@status.account.id}]",
        payload: pending_status_params, url: request.original_url, activity_type: 'content_moderation', entity_id: @status.id, entity_type: 'post', partner: @status.account)
      NotifyService.new.call(@status.account, :rejected_group_status, @group)
    end
    render_empty_success
  end

  private

  def set_group
    @group = Group.find(params[:group_id])
  end

  def set_statuses
    @statuses = cached_group_pending_statuses
  end

  def cached_group_pending_statuses
    cache_collection_paginated_by_id(
      group_pending_statuses,
      Status,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id)
    )
  end

  def group_pending_statuses
    if current_account
      Status.where(group_id: @group[:id], visibility: 'pending').order(id: :desc)
    else
      return []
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

  def records_continue?
    @accounts.size == limit_param(DEFAULT_ACCOUNTS_LIMIT)
  end

  def pagination_params(core_params)
    params.slice(:limit).permit(:limit).merge(core_params)
  end

  def unlimited?
    params[:limit] == '0'
  end

  def pending_status_params
    params.permit(:visibility, :note)
  end
end
