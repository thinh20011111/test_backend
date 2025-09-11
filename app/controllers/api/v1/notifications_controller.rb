# frozen_string_literal: true

class Api::V1::NotificationsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:notifications' }, except: [:clear, :dismiss]
  before_action -> { doorkeeper_authorize! :write, :'write:notifications' }, only: [:clear, :dismiss]
  before_action :require_user!
  after_action :insert_pagination_headers, only: :index

  DEFAULT_NOTIFICATIONS_LIMIT = 10

  def index
    @notifications = load_notifications
    render json: @notifications, each_serializer: REST::NotificationSerializer, status_relationships: StatusRelationshipsPresenter.new(target_statuses_from_notifications.pluck(:id), current_user&.account_id),
           account_relationships: AccountRelationshipsPresenter.new(@notifications.pluck(:from_account_id), current_account.id)
  end

  def show
    @notification = current_account.notifications.without_suspended.find(params[:id])
    render json: @notification, serializer: REST::NotificationSerializer,
           account_relationships: AccountRelationshipsPresenter.new([@notification.from_account_id], current_account.id)
  end

  def read
    @notification = current_account.notifications.without_suspended.find(params[:id])
    @notification.update(read: true)
    Web::ReadNotificationWorker.perform_async(current_account.id, @notification.id)
    render json: @notification, serializer: REST::NotificationSerializer
  end

  def clear
    current_account.notifications.delete_all
    render_empty
  end

  def dismiss
    current_account.notifications.find_by!(id: params[:id]).destroy!
    render_empty
  end

  private

  def home_comment_statuses
    account_home_comment.get(
      limit_param(500)
    )
  end

  def home_favourite_statuses
    account_favourite_feed.get(
      limit_param(500)
    )
  end

  def account_favourite_feed
    FavouriteFeed.new(current_account.id)
  end

  def account_home_comment
    CommentFeed.new(current_account)
  end

  def load_notifications
    notifications = browserable_account_notifications.includes([:favourite, status: [:group], from_account: [:account_stat, avatar_media: [:frame]]]).to_a_paginated_by_id(
      limit_param(DEFAULT_NOTIFICATIONS_LIMIT),
      params_slice(:max_id, :since_id, :min_id)
    )
    notification_types = notifications.pluck(:type).map(&:to_sym)
    if (Notification::STATUS_TYPES & notification_types).present?
      Notification.preload_cache_collection(notifications, :status, Notification::STATUS_TYPES, [status: Status.reblog_associated]) do |target_statuses|
        cache_collection(target_statuses, Status, Status.reblog_associated)
      end
    end

    if (Notification::PAGE_TYPES & notification_types).present?
      page_includes = [:avatar_media]
      Notification.preload_cache_collection(notifications, :page, Notification::PAGE_TYPES, [page: page_includes]) do |pages|
        cache_collection(pages, Page, page_includes)
      end
    end

    if (Notification::GROUP_TYPES & notification_types).present?
      group_includes = [:banner]
      Notification.preload_cache_collection(notifications, :group, Notification::GROUP_TYPES, [group: group_includes]) do |groups|
        cache_collection(groups, Group, group_includes)
      end
    end

    if (Notification::EVENT_TYPES & notification_types).present?
      event_includes = [:banner]
      Notification.preload_cache_collection(notifications, :event, Notification::EVENT_TYPES, [event: event_includes]) do |events|
        cache_collection(events, Event, event_includes)
      end
    end

    if (Notification::PROJECT_TYPES & notification_types).present?
      project_includes = [:banner]
      Notification.preload_cache_collection(notifications, :project, Notification::PROJECT_TYPES, [project: project_includes]) do |projects|
        cache_collection(projects, Event, project_includes)
      end
    end

    favourite_types = [:favourite]
    if (favourite_types & notification_types).present?
      favourite_includes = [account: [avatar_media: [:frame]], page: [:avatar_media], status: Status.reblog_associated]
      Notification.preload_cache_collection(notifications, :favourite, favourite_types, [favourite: favourite_includes]) do |favourite|
        cache_collection(favourite, Favourite, favourite_includes)
      end
    end

    if (Notification::REPORT_VIOLATION_TYPES & notification_types).present?
      Notification.preload_cache_collection(notifications, :report_violation, Notification::REPORT_VIOLATION_TYPES, [report_violation: ReportViolation.associations]) do |report|
        cache_collection(report, ReportViolation, ReportViolation.associations)
      end
    end

    if (Notification::COMPLAIN_REPORT_TYPES & notification_types).present?
      Notification.preload_cache_collection(notifications, :complain, Notification::COMPLAIN_REPORT_TYPES, [complain_report: ComplainReport.associations]) do |complain|
        cache_collection(complain, ComplainReport, ComplainReport.associations)
      end
    end

    notifications
  end

  def browserable_account_notifications
    market_type = %w(notification_template update_delivery_address) + Notification::PAYMENT_TYPES +
                  Notification::ORDER_TYPES + Notification::PRODUCT_TYPES + Notification::CAMPAIGN_TYPES +
                  Notification::COMPLAIN_TYPES + Notification::BRAND_TYPES + Notification::REFUND_REQUEST_TYPES +
                  Notification::COMPLAIN_REPORT_MK_TYPES

    scope = current_account.notifications.without_suspended.browserable(exclude_types, from_account)
    scope = scope.merge(Notification.where(read: params[:read])) if params[:read]
    if params[:type]
      scope = if params[:type][0] == 'update_order_status'
                scope.merge(Notification.where(type: %w(update_order_status status_refund_request)))
              elsif params[:type][0] == 'product_status'
                scope.merge(Notification.where(type: %w(product_status approved_custom_brand rejected_custom_brand)))
              elsif params[:type][0] == 'promotion'
                scope.merge(Notification.where(type: %w(notification_template new_campaign)))
              else
                scope.merge(Notification.where(type: params[:type]))
              end
    end
    if params[:page_id].present?
      if PageAccount.where(page_id: params[:page_id], account_id: current_account.id, role: [:admin, :moderator, :owner]).exists?
        scope = scope.merge(Notification.where(page_owner_id: params[:page_id]))
      else
        raise Mastodon::NotPermittedError
      end
    end
    if params[:notification_type] == 'market'
      scope = scope.merge(Notification.where(type: market_type))
    elsif params[:notification_type] == 'emso'
      scope = scope.merge(Notification.where.not(type: market_type))
    end
    scope
  end

  def target_statuses_from_notifications
    @notifications.reject { |notification| notification.target_status.nil? }.map(&:target_status)
  end

  def insert_pagination_headers
    set_pagination_headers(next_path, prev_path)
  end

  def next_path
    unless @notifications.empty?
      api_v1_notifications_url pagination_params(max_id: pagination_max_id)
    end
  end

  def prev_path
    unless @notifications.empty?
      api_v1_notifications_url pagination_params(min_id: pagination_since_id)
    end
  end

  def pagination_max_id
    @notifications.last.id
  end

  def pagination_since_id
    @notifications.first.id
  end

  def exclude_types
    val = params.permit(exclude_types: [])[:exclude_types] || []
    val = [val] unless val.is_a?(Enumerable)
    val
  end

  def from_account
    params[:account_id]
  end

  def pagination_params(core_params)
    params.slice(:limit, :exclude_types).permit(:limit, exclude_types: []).merge(core_params)
  end
end
