# frozen_string_literal: true

class Api::V1::AllowNotificationPostsController < Api::BaseController
  before_action :require_user!

  def create
    @allow_notification = current_account.allow_notification_posts.where(status_id: allow_params[:status_id]).first_or_create!
    @allow_notification.update(allow: allow_params[:allow])
    render_empty_success
  end

  def destroy
    @allow_notification = current_account.allow_notification_posts.where(status_id: params[:id])
    @allow_notification.update(allow: false)
    render_empty_success
  end

  def allow_params
    params.permit :status_id, :allow
  end
end
