# frozen_string_literal: true

class Api::Admin::CoursesController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_course, only: [:show, :verify_respond, :update]

  def index
    @course = load_course
    render json: @course, adapter: :json, each_serializer: REST::Course::CourseSerializer,
           root: 'data', meta: { total: load_course.count },
           course_relationships: CourseRelationshipsPresenter.new(@course.pluck(:id), current_account.id)
  end

  def show
    render json: @course, serializer: REST::Course::CourseSerializer,
           course_relationships: CourseRelationshipsPresenter.new([@course[:id]], current_account.id)
  end

  def verify_respond
    if current_account.user.moderator? || current_account.user.admin?
      ApplicationRecord.transaction do
        if @course.status == 'pending'
          if params[:status] == 'rejected'
            if params[:note].nil?
              render json: { message: 'error', error: true, reason: "Lý do từ chối không được để trống." }, status: 422
            else
              @course.update(status: 'rejected', note: params[:note], from_account_id: current_account.id)
              render json: { message: 'verify_respond', type: params[:status], reason: params[:note] }
              NotifyService.new.call(@course.account, :rejected_course, @course)
            end
          elsif params[:status] == 'approved'
            @course.update(status: 'approved', note: params[:note], from_account_id: current_account.id)
            render_empty_success
            NotifyService.new.call(@course.account, :approved_course, @course)
          end
        else
          render json: { message: 'error', error: true }, status: 422
        end
      end
    else
      render json: { message: 'error', error: true }, status: 422
    end
  end

  def update
    if current_account.user.admin? && @course.status == 'pending'
      User.find_by!(moderator: true, account_id: params[:moderator_id])
      @course.update!(moderator_id: params[:moderator_id])
      render json: @course, serializer: REST::Course::CourseSerializer
    else
      raise Mastodon::ValidationError, 'Bạn không thể cập nhật'
    end
  end

  private

  def set_course
    @course = Course.find_by!(id: params[:id])
  end

  def load_course
    @course = Course.reorder(id: :desc)
    if current_account.user.moderator?
      @course = @course.merge(Course.where(moderator_id: current_account.id))
    end
    @course = @course.merge(Course.search_by_title(params[:q])) if params[:q]
    @course = @course.merge(Course.where(course_category_id: params[:course_category_id])) if params[:course_category_id]
    @course = @course.merge(Course.where('price >= ?', params[:price_min])) if params[:price_min]
    @course = @course.merge(Course.where('price <= ?', params[:price_max])) if params[:price_max]
    @course = @course.merge(Course.where(status: params[:status])) if params[:status].present?

    @course.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end
end
