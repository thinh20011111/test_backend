# frozen_string_literal: true

class Api::V1::Projects::FaqsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_project
  before_action :set_faq, only: [:update, :destroy]

  def index
    @faq = Faq.where(project_id: params[:project_id])
    render json: @faq
  end

  def create
    authorize @project, :update?
    @faq = Faq.create!(faq_params.merge(project_id: params[:project_id]))
    render json: @faq
  end

  def update
    authorize @project, :update?
    @faq.update(faq_params)
    render json: @faq
  end

  def destroy
    authorize @project, :update?
    @faq.destroy!
    render_empty_success
  end

  private

  def set_faq
    @faq = Faq.find_by!(id: params[:id])
  end

  def set_project
    @project = Project.find_by!(id: params[:project_id])
  end

  def faq_params
    params.permit(:question, :answer)
  end
end
