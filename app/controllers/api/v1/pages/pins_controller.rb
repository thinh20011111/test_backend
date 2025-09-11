# frozen_string_literal: true

class Api::V1::Pages::PinsController < Api::BaseController
  include Authorization

  before_action :require_user!
  before_action :set_page

  def show
    @statuses = @page.statuses.includes(:status_pin).where.not(status_pin: { id: nil }).reorder('status_pin.created_at desc')
    render json: @statuses, each_serializer: REST::StatusSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_account[:id]),
           pinned: true
  end

  def set_page
    @page = Page.find(params[:page_id])
  end
end
