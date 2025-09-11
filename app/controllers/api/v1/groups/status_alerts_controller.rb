# frozen_string_literal: true

class Api::V1::Groups::StatusAlertsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write, :'write:groups' }
  before_action :require_user!
  before_action :set_group
  before_action :set_status, only: [:destroy, :approve_request]

  def show
    authorize @group, :update_account?
    @statuses = @group.group_status_alerts.joins(:status).order(id: :desc)
    case params['entity']
    when 'status'
      @statuses = @statuses.where(comment_id: nil)
    when 'comment'
      @statuses = @statuses.where.not(comment_id: nil)
    end
    @statuses = cache_collection_paginated_by_id(@statuses,
                                                 GroupStatusAlert,
                                                 limit_param(DEFAULT_STATUSES_LIMIT),
                                                 params_slice(:max_id, :since_id, :min_id, :offset),
                                                 [comment: [:comment_stat, account: [:avatar_media]], status: [:status_stat, account: [:avatar_media], page_owner: [:avatar_media]]])
    render json: @statuses, each_serializer: REST::GroupStatusAlertSerializer,
           account_relationships: AccountRelationshipsPresenter.new(@statuses.map { |alert| alert.status.account_id }, current_account.id)
  end

  def destroy
    if params[:comment_id].nil?
      @status_alert = GroupStatusAlert.find_by(group: @group, status: @status)
      if @status_alert.present?
        @status_alert.destroy!
      end
  
      authorize @status, :destroy?
      @status.discard
      RemovalWorker.perform_async(@status.id, redraft: true)

      @status.replies.each do |child1|
        child1.discard
        RemovalWorker.perform_async(@child1, redraft: true)
      end
      thread = @status.thread
      if @status.thread.present?
        thread&.decrement_count!(:replies_count)
        thread&.decrement_count!(:replies_total)
      end
    else
      @status_alert = GroupStatusAlert.find_by(group: @group, status: @status, comment_id: params[:comment_id])
      if @status_alert.present?
        @status_alert.destroy!
        DestroyCommentService.new.call(@status_alert.comment)
      end
    end
    render_empty_success
  end

  def approve_request
    authorize @group, :update_account?
    @status_alert = GroupStatusAlert.find_by(group: @group, status: @status)
    if @status_alert.present?
      @status_alert.destroy!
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
end
