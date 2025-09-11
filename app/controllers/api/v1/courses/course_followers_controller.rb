# frozen_string_literal: true

class Api::V1::Courses::CourseFollowersController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_course
  before_action :set_course_followers, only: [:destroy]

  def show
    @course_followers = list_follower
    render json: @course_followers, each_serializer: REST::Course::CourseFollowerSerializer
  end

  def create
    @course_followers = CourseFollower.where(course_id: @course.id, account_id: current_account.id).first_or_initialize
    unless @course_followers.persisted?
      @course_followers.save!
    end
    render_empty_success
  end

  def destroy
    @course_followers.destroy!
    render_empty_success 
  end

  private

  def set_course
    @course = Course.find_by!(id: params[:course_id])
  end

  def set_course_followers
    @course_followers = CourseFollower.find_by!(course_id: @course.id, account_id: current_account.id)
  end

  def list_follower
    @course_followers = CourseFollower.where(course_id: @course.id)
    @course_followers.order(id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end
end
