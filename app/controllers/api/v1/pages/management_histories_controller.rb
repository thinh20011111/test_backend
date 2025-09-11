# frozen_string_literal: true

class Api::V1::Pages::ManagementHistoriesController < Api::BaseController
  include Authorization

  before_action :require_user!
  before_action :set_page

  def show
    authorize @page, :update?
    @histories = load_history
    render json: @histories, each_serializer: REST::Page::PageManagementHistorySerializer
  end

  private

  def load_history
    @activity_logs = PageManagementHistory.where(page: @page).includes([:account, :target_account])
    @activity_logs = if params[:sort_direction]
                       @activity_logs.reorder(created_at: params[:sort_direction])
                     else
                       @activity_logs.reorder(created_at: :desc)
                     end
    if params[:activity_type].present?
      @activity_logs = @activity_logs.where(activity_type: params[:activity_type])
    end
    if params[:account_id]
      @activity_logs = @activity_logs.where(account_id: params[:account_id])
    end
    @activity_logs = @activity_logs.page(params[:page])
  end

  def set_page
    @page = Page.find(params[:page_id])
  end
end
