# frozen_string_literal: true

class Api::Admin::FeedbacksController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_feedback, only: [:show, :update]

  def index
    @feedbacks = load_feedbacks.page(params[:page]).per(limit_param(20))

    render json: @feedbacks, adapter: :json, each_serializer: REST::FeedbackSerializer,
           root: 'data', meta: { total: load_feedbacks.count }
  end

  def show
    render json: @feedback, serializer: REST::FeedbackSerializer
  end

  def handle_bad_status(feedback)
    @status = Status.find_by!(id: feedback.entity_id)
    if params[:status] == 'approved' && @status
      if params[:post_category_id].nil?
        render json: { message: 'error', error: true, reason: 'Danh mục bài viết không được để trống.' }, status: 422
        return
      else
        # LocalNotificationWorker.perform_async(@feedback.account_id, @feedback.id, @feedback.class.name, :approved_feed_back_bad_status)
        LocalNotificationProducer.call({ receiver_account_id: @feedback.account_id, activity_id: @feedback.id, activity_class_name: @feedback.class.name, type: :approved_feed_back_bad_status })
        DistributionWorker.perform_async(@status.id)
        @status.update!(post_category_id: params[:post_category_id])
        @feedback.update!(status: :approved, note: params[:note], from_account_id: current_account.id)
      end
    elsif params[:status] == 'rejected' && @status
      if params[:note].nil?
        render json: { message: 'error', error: true, reason: 'Lý do từ chối không được để trống.' }, status: 422
        return
      else
        # LocalNotificationWorker.perform_async(@feedback.account_id, @feedback.id, @feedback.class.name, :rejected_feed_back_bad_status)
        LocalNotificationProducer.call({ receiver_account_id: @feedback.account_id, activity_id: @feedback.id, activity_class_name: @feedback.class.name, type: :rejected_feed_back_bad_status })
        @status.discard
        @feedback.update!(status: :rejected, note: params[:note], from_account_id: current_account.id)
      end
    elsif @status.nil?
      render json: { message: 'error', error: true, reason: 'Không tìm thấy bài viết.' }, status: 400
      return
    end
    render json: { message: 'succes', error: false, reason: 'Xử lí thành công' }, status: 200
  end

  def update
    if @feedback.feedback_category_id == 4
      handle_bad_status(@feedback)
      return
    end
    if @feedback.status == 'pending' && params[:status] == 'approved'
      @feedback.update!(status: :approved, note: params[:note], from_account_id: current_account.id)
      # LocalNotificationWorker.perform_async(@feedback.account_id, @feedback.id, @feedback.class.name, :approved_feedback)
      LocalNotificationProducer.call({ receiver_account_id: @feedback.account_id, activity_id: @feedback.id, activity_class_name: @feedback.class.name, type: :approved_feedback })
    elsif @feedback.status == 'pending' && params[:status] == 'rejected'
      if params[:note].nil?
        render json: { message: 'error', error: true, reason: 'Lý do từ chối không được để trống.' }, status: 422
      else
        @feedback.update!(status: :rejected, note: params[:note], from_account_id: current_account.id)
      end
    else
      raise Mastodon::NotPermittedError
    end
    render json: @feedback, serializer: REST::FeedbackSerializer
  end

  private

  def set_feedback
    @feedback = Feedback.find_by!(id: params[:id])
  end

  def load_feedbacks
    @feedbacks = Feedback.reorder(id: :desc)
    @feedbacks = @feedbacks.reorder(created_at: :desc) if params[:sort_by] == 'lastest'
    @feedbacks = @feedbacks.reorder(created_at: :asc) if params[:sort_by] == 'oldest'
    @feedbacks = @feedbacks.merge(Feedback.where(feedback_type: params[:feedback_type])) if params[:feedback_type]
    @feedbacks = @feedbacks.merge(Feedback.where(status: params[:status])) if params[:status]
    @feedbacks = @feedbacks.merge(Feedback.where(from_account_id: params[:from_account_id])) if params[:from_account_id]
    @feedbacks = @feedbacks.merge(Feedback.where(account_id: params[:account_id])) if params[:account_id]
    @feedbacks = @feedbacks.merge(Feedback.where(id: params[:id])) if params[:id]
    @feedbacks
  end
end
