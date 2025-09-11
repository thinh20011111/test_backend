# frozen_string_literal: true

class Api::V1::Groups::ActivityLogsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read, :'read:groups' }, only: [:show]
  before_action -> { doorkeeper_authorize! :write, :'write:groups' }, except: [:show]

  before_action :require_user!
  before_action :set_group
  before_action :set_actvity_logs, only: [:show]

  def update
    authorize @group, :update?
    @activity_log = GroupActivityLog.find(params[:activity_log_id])
    @activity_log.update(activity_logs_params)
    render json: @activity_log, serializer: REST::GroupActivityLogSerializer
  end

  def show
    authorize @group, :update?
    render json: @activity_logs, each_serializer: REST::GroupActivityLogSerializer
  end

  private

  def set_group
    @group = Group.find(params[:group_id])
  end

  def set_actvity_logs
    @activity_logs = GroupActivityLog.where(group: @group).includes([:account]).order(created_at: :desc)
    if params[:date]
      date = Date.parse(params[:date])
      @activity_logs = @activity_logs.where(created_at: date.midnight..date.end_of_day)
    end
    if params[:activity_type].present?
      @activity_logs = @activity_logs.where(activity_type: params[:activity_type])
    end
    if params[:account_id]
      @activity_logs = @activity_logs.where(account_id: params[:account_id])
    end
    if params[:partner_id]
      @activity_logs = @activity_logs.where(partner_id: params[:partner_id])
    end
    if params[:has_note].present?
      @activity_logs = if ActiveModel::Type::Boolean.new.cast(params[:has_note])
                         @activity_logs.where.not(note: nil)
                       else
                         @activity_logs.where(note: nil)
                       end
    end
    if params[:created_at]
      @activity_logs = @activity_logs.include(:status).where(created_at: params[:created_at])
    end
    @activity_logs = @activity_logs.page(params[:page])
  end

  def activity_logs_params
    params.permit(:note)
  end
end
