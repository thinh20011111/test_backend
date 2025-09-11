# frozen_string_literal: true

class Api::Admin::AccountsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!

  def index
    @query_user = Account.all

    if params[:q].present?
      @query_user = @query_user.where(id: Account.search_by_name(params[:q]).select(:id) + [params[:q]])
    end
    if params[:start_date].present? && params[:end_date].present?
      start_date = Time.zone.parse(params[:start_date]).beginning_of_day
      end_date = Time.zone.parse(params[:end_date]).end_of_day
      @query_user = @query_user.where(created_at: start_date..end_date)
    end

    # Danh sách các field được phép sắp xếp
    allowed_fields = %w(id display_name created_at)
    order_field = params[:order_field].presence_in(allowed_fields) || 'id'

    # Kiểm tra order_orien (chỉ chấp nhận 'asc' hoặc 'desc')
    order_orien = params[:order_orien].to_s.downcase == 'asc' ? 'asc' : 'desc'

    @query_user = @query_user.order("#{order_field} #{order_orien}")
    includes = [:user]
    total = @query_user.count
    @query_user = @query_user.includes(includes).page(params[:page]).per(limit_param(20))

    render json: @query_user, adapter: :json, each_serializer: REST::Admin::Lightweight::AccountSerializer,
           root: 'data', meta: { total: total }
  end

  def list_admin
    @list_admin = load_list_admin.page(params[:page]).per(limit_param(20))
    render json: @list_admin, adapter: :json, each_serializer: REST::Lightweight::AccountSerializer,
           root: 'data', meta: { total: @list_admin.count }
  end

  def load_list_admin
    cached_list_admin
  end

  def cached_list_admin
    @list_admin = Account.includes(:user).where(users: { admin: true })
    @list_admin
  end
end
