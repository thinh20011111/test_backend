# frozen_string_literal: true

class Api::V1::CourseLessonsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_chapter, only: [:index, :create, :update, :destroy]
  before_action :set_course_lesson, only: [:show, :update, :destroy]

  def index
    @course_lessons = list_lessons
    render json: @course_lessons, each_serializer: REST::Course::CourseLessonSerializer
  end

  def show
    render json: @course_lesson, serializer: REST::Course::CourseLessonSerializer
  end

  def create
    authorize @chapter.course, :update?
    if params[:lesson_attachments].count >= 20
      raise Mastodon::ValidationError, 'Số lượng tài liệu không được vượt quá 20'
    end

    @course_lesson = CourseLesson.create!(lesson_params.merge(course_chapter: @chapter))
    params[:lesson_attachments]&.each do |lesson_attachment_id|
      media = MediaAttachment.find_by!(account: current_account, id: lesson_attachment_id)
      @lesson_attachment = CourseLessonAttachment.create!(course_lesson: @course_lesson, attachment: media)
    end
    render json: @course_lesson, serializer: REST::Course::CourseLessonSerializer
  end

  def update
    authorize @chapter.course, :update?

    update_params = lesson_params
    @course_lesson.update!(update_params)

    if params[:lesson_attachments].present?
      if params[:lesson_attachments].count >= 20
        raise Mastodon::ValidationError, 'Số lượng tài liệu không được vượt quá 20'
      end
      @course_lesson.course_lesson_attachments.where.not(attachment_id: params[:lesson_attachments]).delete_all
      params[:lesson_attachments]&.each do |lesson_attachment_id|
        media = MediaAttachment.find_by!(account: current_account, id: lesson_attachment_id)
        @lesson_attachment = CourseLessonAttachment.where(course_lesson: @course_lesson, attachment: media).first_or_initialize
        unless @lesson_attachment.persisted?
          @lesson_attachment.save
        end
      end
    end
    render json: @course_lesson, serializer: REST::Course::CourseLessonSerializer
  end

  def destroy
    authorize @chapter.course, :update?
    @course_lesson.destroy!
    render_empty_success
  end

  private

  def lesson_params
    params.permit(:title, :ordinal_number, :description_lesson)
  end

  def set_chapter
    @chapter = CourseChapter.find_by!(id: params[:chapter_id])
  end

  def set_course_lesson
    @course_lesson = CourseLesson.find_by!(id: params[:id])
  end

  def list_lessons
    @list_lessons = CourseLesson.where(course_chapter_id: @chapter.id)
    @list_lessons.order(ordinal_number: :asc, created_at: :asc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end
end
