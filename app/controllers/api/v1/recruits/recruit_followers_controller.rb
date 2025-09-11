# frozen_string_literal: true

class Api::V1::Recruits::RecruitFollowersController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_recruit
  before_action :set_recruit_follower, only: [:destroy]

  def show
    @recruit_follower= list_follower
    render json: @recruit_follower, each_serializer: REST::Recruit::RecruitFollowerSerializer
  end

  def create
    @recruit_follower = RecruitFollower.where(recruit_id: @recruit.id, account_id: current_account.id).first_or_initialize
    unless @recruit_follower.persisted?
      @recruit_follower.save
    end
    # LocalNotificationWorker.perform_async(@recruit.account_id, @recruit_follower.id, @recruit_follower.class.name, :recruit_follower)
    render_empty_success
  end

  def destroy
    @recruit_follower.destroy!
    render_empty_success
  end

  private

  def set_recruit
    @recruit = Recruit.find_by!(id: params[:recruit_id])
  end

  def set_recruit_follower
    @recruit_follower = RecruitFollower.find_by!(recruit_id: @recruit.id, account_id: current_account.id)
  end

  def list_follower
    @recruit_follower = RecruitFollower.where(recruit_id: @recruit.id)
    @recruit_follower.order(id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end
end
