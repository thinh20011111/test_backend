# frozen_string_literal: true

class Api::V1::Courses::CourseChaptersController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_course
  before_action :set_course_chapters, only: [:update, :destroy]

  def index
    count = list_chapters.count
    @course_chapters = cache_collection_paginated_by_id(list_chapters,
                                                        CourseChapter,
                                                        limit_param(DEFAULT_STATUSES_LIMIT),
                                                        params_slice(:max_id, :since_id, :min_id, :offset)
                                                        )
    render json: @course_chapters, adapter: :json, each_serializer: REST::Course::CourseChapterSerializer,
           root: 'data', meta: { total: count }
  end

  def create
    authorize @course, :update?
    @course_chapters = CourseChapter.create!(chapter_params.merge(course: @course))
    render json: @course_chapters, serializer: REST::Course::CourseChapterSerializer
  end

  def update
    authorize @course, :update?
    update_params = chapter_params
    @course_chapters.update!(update_params)
    render json: @course_chapters, serializer: REST::Course::CourseChapterSerializer
  end

  def destroy
    authorize @course, :update?
    @course_chapters.destroy!
    render_empty_success
  end

  private

  def chapter_params
    params.permit(:title, :ordinal_number)
  end

  def set_course
    @course = Course.find_by!(id: params[:course_id])
  end

  def set_course_chapters
    @course_chapters = CourseChapter.find_by!(id: params[:id])
  end

  def list_chapters
    CourseChapter.where(course_id: @course.id).order(ordinal_number: :asc, created_at: :asc)
  end
end
