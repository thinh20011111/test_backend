# frozen_string_literal: true

class Api::V1::Courses::CourseFaqsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_course
  before_action :set_faq, only: [:update, :destroy]

  def index
    @faq = CourseFaq.where(course_id: params[:course_id])
    render json: @faq
  end

  def create
    authorize @course, :update?
    @faq = CourseFaq.create!(faq_params.merge(course_id: params[:course_id]))
    render json: @faq
  end

  def update
    authorize @course, :update?
    @faq.update(faq_params)
    render json: @faq
  end

  def destroy
    authorize @course, :update?
    @faq.destroy!
    render_empty_success
  end

  private

  def set_faq
    @faq = CourseFaq.find_by!(id: params[:id])
  end

  def set_course
    @course = Course.find_by!(id: params[:course_id])
  end

  def faq_params
    params.permit(:question, :answer)
  end
end
