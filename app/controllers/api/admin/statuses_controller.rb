# frozen_string_literal: true
class Api::Admin::StatusesController < Api::BaseController
  before_action :check_staff!

  def index
    @statuses = cache_collection(load_statuses, Status)

    render json: @statuses, adapter: :json, each_serializer: REST::Admin::StatusSerializer,
           root: 'data', meta: { total: load_statuses.count }
  end

  def reset_bad_status
    @status = Status.find(params[:id])
    if @status.post_category_id == Status::CATEGORY_DOC_HAI
      @status.update!(post_category_id: Status::CATEGORY_UNKNOW)
    end
    render_empty_success
  end

  def destroy
    @status = Status.find(params[:id])
    @status.update!(post_category_id: 1)

    LocalNotificationWorker.new.perform(@status.account_id, @status.id, 'Status', 'deleted_status', nil, nil, { note: params[:note_admin] })
    if @status.post_type == 'moment'
      @status.account.account_stat&.decrement!(:moments_count)
    end
    DestroyStatusService.new.call(@status)
    RemovalWorker.perform_async(@status.id)
  end

  private

  def load_statuses
    Status.without_replies.where.not(post_type: :media).where(created_at: 1.month.ago..Time.now.utc).order(updated_at: :desc).page(params[:page]).per(10)
  end
end
