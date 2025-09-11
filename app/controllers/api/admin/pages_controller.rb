# frozen_string_literal: true

class Api::Admin::PagesController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_page, only: [:show, :update, :verification_title]
  def index
    pages = load_pages.page(params[:page]).per(limit_param(20))
    render json: pages, adapter: :json, each_serializer: REST::Admin::PageSerializer,
           root: 'data', meta: { total: load_pages.count }
  end

  def verification_title
    if @page.request_change_title_page.new_title.nil?
      raise Mastodon::ValidationError, 'Trang không có yêu cầu đổi tên'
    end
    if params[:status] == 'approved'
      @page.update(title: @page.request_change_title_page.new_title)
      @page.request_change_title_page.update(note_admin: nil, account_approve_id: current_account.id)
      # LocalNotificationWorker.perform_async(@page.account.id, @page.request_change_title_page.id, @page.request_change_title_page.class.name, :approved_change_title)
      LocalNotificationProducer.call({ receiver_account_id: @page.account.id, activity_id: @page.request_change_title_page.id, activity_class_name: @page.request_change_title_page.class.name, type: :approved_change_title })
    end
    if params[:status] == 'rejected'
      if params[:note_admin_title].blank?
        raise Mastodon::ValidationError, 'Lí do từ chối không được từ chối'
      end
      @page.request_change_title_page.update(note_admin: params[:note_admin_title], account_approve_id: current_account.id)
      # LocalNotificationWorker.perform_async(@page.account.id, @page.request_change_title_page.id, @page.request_change_title_page.class.name, :rejected_change_title)
      LocalNotificationProducer.call({ receiver_account_id: @page.account.id, activity_id: @page.request_change_title_page.id, activity_class_name: @page.request_change_title_page.class.name, type: :rejected_change_title })
    end
    @page.request_change_title_page.update(new_title: nil)
    render json: { success: 'Xử lí thành công' }
  end

  def show
    render json: @page, serializer: REST::Admin::PageSerializer
  end

  def update
    @page.update(update_page_params.merge(account_approve_id: current_account.id))
    render json: @page, serializer: REST::Admin::PageSerializer
  end

  private

  def set_page
    @page = Page.find_by!(id: params[:id])
  end

  def load_pages
    scope = Page.order('approval_time DESC NULLS LAST').order(id: :desc)
    scope = scope.search_by_title(params[:name]) if params[:name]
    scope = scope.where(relationship: params[:relationship]) if params[:relationship]
    scope = scope.where(shop_mall: params[:shop_mall]) if params[:shop_mall]
    scope = if params[:page_purpose].nil?
              scope.where(page_purpose: %w(sell_courses sell_products page_content))
            else
              scope.where(page_purpose: params[:page_purpose])
            end
    if params[:type_verification] == 'identity_verification'
      scope = scope.where(id: PageIdentityVerification.reorder(created_at: :desc).select(:page_id)) if params[:sort_by] == 'lastest'
      scope = scope.where(id: PageIdentityVerification.reorder(created_at: :asc).select(:page_id)) if params[:sort_by] ==  'oldest'
      scope = scope.includes(:status_identity_verification).where(status_identity_verification: { status: params[:status] }) if params[:status]
    end
    if params[:type_verification] == 'blood_verification'
      scope = scope.where(id: PageBloodDonation.reorder(created_at: :desc).select(:page_id)) if params[:sort_by] == 'lastest'
      scope = scope.where(id: PageBloodDonation.reorder(created_at: :asc).select(:page_id)) if params[:sort_by] ==  'oldest'
      scope = scope.includes(:page_blood_donation).where(page_blood_donation: { status: params[:status] }) if params[:status]
    end
    scope
  end

  def update_page_params
    params.permit(
      :relationship,
      :employee_id,
      :status,
      :shop_mall
    )
  end
end
