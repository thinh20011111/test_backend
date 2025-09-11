# frozen_string_literal: true

class Api::V1::StatusActivityController < Api::BaseController
  before_action :require_user!
  before_action :set_peginate
  PER_PAGE = 10

  def index
    @lists = StatusActivity.all
    @lists = @lists.search_by_name(params[:keyword]) if params[:keyword].present?
    @lists = @lists.where(data_type: params[:type]).includes([:parent]).where(parent_id: nil).page(@page).per(@per_page)
    render json: @lists, adapter: :json, each_serializer: REST::StatusActivitySerializer, root: 'data', meta: { total: @lists.total_count }
  end

  def children
    @status_activity = StatusActivity.find(params[:id])
    @lists = StatusActivity.where(parent_id: @status_activity[:id]).page(@page).per(@per_page)
    @lists = @lists.search_by_name(params[:keyword]) if params[:keyword].present?
    render json: @lists, adapter: :json, each_serializer: REST::StatusActivitySerializer, root: 'data', meta: { total: @lists.total_count }
  end

  private

  def set_peginate
    @per_page = params[:per_page].to_i <= 0 ? PER_PAGE : params[:per_page].to_i
    @page     = params[:page].to_i <= 0 ? 1 : params[:page].to_i
  end
end
