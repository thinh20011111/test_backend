# frozen_string_literal: true

class Api::V1::Recruits::RecruitAppliesController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_recruit

  def show
    @recruit_apply = list_applies
    render json: @recruit_apply, each_serializer: REST::Recruit::RecruitApplySerializer
  end

  def create
    if @recruit.due_date < Time.zone.now
      raise Mastodon::ValidationError, 'Tin tuyển dụng đã hết hạn'
    end
    unless %w(active suggestion).include?(@recruit.status)
      raise Mastodon::ValidationError, 'Tin tuyển dụng không tồn tại'
    end

    @recruit_apply = RecruitApply.where(apply_params.merge(recruit_id: @recruit.id, account_id: current_account.id, status: :pending)).first_or_initialize
    unless @recruit_apply.persisted?
      @recruit_apply.save!
      NotifyService.new.call(@recruit.account, :recruit_apply, @recruit_apply)
    end
    render_empty_success
  end

  def applies_respond
    authorize @recruit, :update?
    ApplicationRecord.transaction do
      if params[:status] == 'rejected'
        RecruitApply.where(recruit: @recruit, account_id: params[:account_id], status: :pending).update(status: params[:status])
        render_empty_success
      elsif params[:status] == 'approved'
        @recruit_apply = RecruitApply.find_by!(recruit_id: @recruit[:id], account_id: params[:account_id])
        @recruit_apply.update(status: 'approved')
        # LocalNotificationWorker.perform_async(@recruit_apply.account_id, @recruit_apply.id, @recruit_apply.class.name, :accept_recruit_apply)
        LocalNotificationProducer.call({ receiver_account_id: @recruit_apply.account_id, activity_id: @recruit_apply.id, activity_class_name: @recruit_apply.class.name, type: :accept_recruit_apply })

        render_empty_success
      else
        render json: { message: 'error', error: true }, status: 422
      end
    end
  end

  private

  def apply_params
    params.permit(:account_information, :template)
  end

  def set_recruit
    @recruit = Recruit.find_by!(id: params[:recruit_id])
  end

  def list_applies
    @recruit_apply = RecruitApply.where(recruit_id: @recruit.id)
    @recruit_apply = @recruit_apply.merge(RecruitApply.where(status: params[:status])) if params[:status]
    @recruit_apply.order(id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end
end
