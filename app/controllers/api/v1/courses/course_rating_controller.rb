# frozen_string_literal: true

class Api::V1::Courses::CourseRatingController < Api::BaseController
  include Authorization
  MAX_TIME_RATING = 7.days.freeze

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_course, only: [:index, :create, :update]
  before_action :set_rating, only: [:update, :destroy]

  def index
    @rating = CourseRating.where(course_id: @course.id)
    @rating.reorder(id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )

    render json: @rating, each_serializer: REST::Course::CourseRatingSerializer
  end

  def create
    @course_participant = CourseParticipant.find_by(account_id: current_account.id, course_id: @course.id)
    if @course_participant.blank?
      raise Mastodon::ValidationError, 'Bạn chưa tham gia khóa học'
    end
    if check_time_rating?
      raise Mastodon::ValidationError, 'Thời hạn để đánh giá là 7 ngày sau khi thanh toán'
    end

    @status_rating = PostStatusService.new.call(current_user.account, course_id: @course.id, media_ids: params[:media_ids], text: params[:status], post_type: 'rating')
    @rating = CourseRating.create!(account_id: current_account.id, course_id: @course.id, rating: params[:rating], comment_id: @status_rating.id)

    render json: @rating, serializer: REST::Course::CourseRatingSerializer
  end

  def update
    if check_time_rating?
      raise Mastodon::ValidationError, 'Thời hạn để đánh giá là 7 ngày sau khi thanh toán'
    end

    if params[:rating].present?
      @rating.update(rating: params[:rating])
    end
    @status_rating = Status.find_by!(id: @rating.comment_id)
    @status_rating = EditStatusService.new.call(@status_rating, media_ids: params[:media_ids], text: params[:status], params: params)
    render json: @rating, serializer: REST::Course::CourseRatingSerializer
  end

  def destroy
    @status_rating = Status.find_by!(id: @rating.comment_id)
    @rating.destroy!
    @status_rating.destroy!
    render_empty_success
  end

  private

  def set_rating
    @rating = CourseRating.find_by!(id: params[:id], account_id: current_account.id)
  end

  def set_course
    @course = Course.find_by!(id: params[:course_id])
  end

  def check_time_rating?
    transaction = Transaction.find_by(account_id: current_account.id, entity_id: @course.id, source_transaction: :payment_course)
    date = transaction[:created_at]
    Time.zone.now > date + MAX_TIME_RATING
  end
end
