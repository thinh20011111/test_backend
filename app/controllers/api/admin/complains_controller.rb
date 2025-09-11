# frozen_string_literal: true

class Api::Admin::ComplainsController < Api::BaseController
  include Authorization
  before_action :set_complain, only: [:show, :update, :destroy]
  before_action :require_user!
  before_action :check_staff!

  def index
    @complains = load_complain.page(params[:page]).per(limit_param(20))
    @complains = cache_collection(@complains, ComplainReport)
    render json: @complains, adapter: :json, each_serializer: REST::ComplainSerializer,
           root: 'data', meta: { total: load_complain.count }
  end

  def approved_complain
    klass = params[:entity_type].classify.safe_constantize
    raise Mastodon::ValidationError, 'Loại dữ liệu không hợp lệ' if klass.nil?
    entity_type = params[:entity_type]
    klass = entity_type.constantize
    entity = klass.find_by!(id: params[:entity_id])
    raise Mastodon::ValidationError, 'Dữ liệu không hợp lệ' if entity.nil?
    if entity_type == 'Account'
      entity.update(suspended_at: nil)
    elsif entity_type == 'Status'
      entity.update(post_category_id: Status::CATEGORY_UNKNOW)
    else
      status = %w(Project Music).include?(entity_type) ? 'approved' : 'active'
      entity.update(status: status)
    end

    receiver_id = entity_type == 'Account' ? entity.id : entity.account_id
    LocalNotificationProducer.call({ receiver_account_id: receiver_id, activity_id: params[:entity_id], activity_class_name: params[:entity_type], type: :approved_complain_report, from_account_id: current_account.id })
    render_empty_success
  end

  def show
    render json: @complain, serializer: REST::ComplainSerializer
  end

  def destroy
    @complain.destroy!
    render_empty_success
  end

  private

  def set_complain
    @complain = ComplainReport.find_by!(id: params[:id])
  end

  def load_complain
    @complain = ComplainReport.order(id: :desc)
    @complain = @complain.reorder(created_at: :desc) if params[:sort_by] == 'latest' # thời gian
    @complain = @complain.reorder(created_at: :asc) if params[:sort_by] == 'oldest'
    @complain = @complain.where(entity_type: params[:entity_type]) if params[:entity_type].present? # loại khiếu nại
    @complain = @complain.where(id: params[:id]) if params[:id].present? # ID khiếu nại
    @complain = @complain.where(account_approve_id: params[:account_approve_id]) if params[:account_approve_id].present? # người duyệt
    @complain = @complain.where(status: params[:status]) if params[:status].present? # trạng thái
    @complain = @complain.where(entity_id: params[:entity_id]) if params[:entity_id].present?        # ID đối tượng khiếu nại
    @complain = @complain.where(account_id: params[:account_id]) if params[:account_id].present?     # ID người khiếu nại
    if params[:report_category_id].present?
      @complain = @complain.joins(:report_violation)
                           .where(report_violations: { report_category_id: params[:report_category_id] })
    end # lý do bị khóa

    @complain
  end
end
