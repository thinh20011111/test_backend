# frozen_string_literal: true

class Api::V1::Pages::FeedbacksController < Api::BaseController
  include Authorization

  before_action :require_user!
  before_action :set_page
  before_action :set_feedbacks, only: [:index]
  before_action :set_feedback, only: [:update, :destroy]

  def create
    @feedback = PageFeedback.create!(feedbacks_params.merge(account: current_account, page: @page))
    update_page_rating
    render json: @feedback, serializer: REST::Page::PageFeedbackSerializer
  end

  def update
    @feedback.update!(feedbacks_params)
    update_page_rating
    render json: @feedback, serializer: REST::Page::PageFeedbackSerializer
  end

  def index
    render json: @feedbacks, each_serializer: REST::Page::PageFeedbackSerializer
  end

  def destroy
    @feedback.destroy!
    update_page_rating
    render_empty_success
  end

  private

  def set_page
    @page = Page.find(params[:page_id])
  end

  def update_page_rating
    @page.update(rating: @page.page_feedbacks.average(:rating) || 0)
  end

  def set_feedback
    @feedback = PageFeedback.find(params[:id])
  end

  def set_feedbacks
    @feedbacks = PageFeedback.where(page_id: @page[:id])
                             .where.not(account_id: PageBlock.where(page_id: @page[:id]).select(:target_account_id))
                             .where.not(account_id: current_account.excluded_from_timeline_account_ids)
                             .page(params[:page]).per(20).includes([:account]).reorder(created_at: :desc).all
  end

  def feedbacks_params
    params.permit(:rating, :content)
  end
end
