# frozen_string_literal: true

class Api::V1::Pages::SettingNotificationsController < Api::BaseController
  include Authorization

  before_action :require_user!
  before_action :set_page

  def update
    authorize @page, :page_admin_or_staff?
    if @page.page_setting_notification.nil?
      PageSettingNotification.create(settings_params.merge(page: @page))
    else
      @page.page_setting_notification.update!(settings_params)
    end
    render json: @page.page_setting_notification, serializer: REST::Page::PageSettingNotificationSerializer
  end

  def show
    authorize @page, :page_admin_or_staff?
    if @page.page_setting_notification.nil?
      PageSettingNotification.create(default_settings.merge(page: @page))
    end
    render json: @page.page_setting_notification, serializer: REST::Page::PageSettingNotificationSerializer
  end

  private

  def set_page
    @page = Page.find(params[:page_id])
  end

  def default_settings
    { global_notifications: true, allow_notifications: true, allow_email_notifications: true, allow_sms_notifications: true, new_message: true, new_page_checkin: true, new_page_mention: true, new_page_review: true, new_post_comment: true,
     new_like: true, new_like_on_page_post: true, new_subscribers_to_event: true, new_followers_of_page: true }
  end

  def settings_params
    params.permit(:global_notifications, :allow_notifications, :allow_email_notifications, :allow_sms_notifications, :new_message, :new_page_checkin, :new_page_mention, :new_page_review, :new_post_comment,
                  :new_like, :new_like_on_page_post, :new_subscribers_to_event, :new_followers_of_page)
  end
end
