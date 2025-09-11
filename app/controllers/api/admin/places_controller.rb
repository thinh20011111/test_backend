# frozen_string_literal: true

class Api::Admin::PlacesController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_place, only: [:show, :update]

  def index
    @place = load_places
    render json: @place, each_serializer: REST::Page::PageSerializer
  end

  def show
    render json: @place, serializer: REST::Page::PageSerializer
  end

  def update
    if @place.is_place && @place.place_id.nil?
      @place.update!(place_id: @place.id)
    end
    render json: @place, serializer: REST::Page::PageSerializer
  end

  private

  def set_place
    @place = Page.find_by!(id: params[:id])
  end

  def load_places
    @places = Page.reorder(id: :desc).where(is_place: true, place_id: nil)
    @places.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end
end
