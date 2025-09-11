# frozen_string_literal: true

class Api::V1::Courses::HostsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_course

  def show
    @accounts = load_accounts
    render json: @accounts, each_serializer: REST::Course::CourseHostSerializer
  end

  def destroy
    CourseHost.where(account: current_account, course: @course).destroy_all
    render_empty_success
  end

  private

  def set_course
    @course = Course.find(params[:course_id])
  end

  def load_accounts
    course_hosts = @course.course_hosts
    course_hosts.paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id], :account_id)
  end
end
