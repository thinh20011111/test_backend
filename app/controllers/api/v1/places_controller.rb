class Api::V1::PlacesController < Api::BaseController
  PLACES_PER_PAGE = 10

  include Authorization

  before_action :require_user!, except: [:index, :show]

  def index
    @places = load_places
    render json: @places, each_serializer: REST::Lightweight::PageSerializer
  end

  def show
    render json: @group, serializer: REST::Page::PageSerializer, individual_group: true
  end

  def convert_to_page
    Place.where.not(place_id: Page.pluck(:place_id)).select(:id).reorder(nil).find_in_batches do |places|
      ConvertToPageWorker.push_bulk(places) do |place|
        [place.id, current_account.id]
      end
    end
    render_empty_success
  end

  def create
    @place = Place.where(place_id: place_params[:place_id]).first
    if @place
      @place.update!(place_params.merge(account: current_account))
    else
      @place = Place.create!(place_params.merge(account: current_account))
    end
    render json: @place, serializer: REST::PlaceSerializer
  end

  def update
    @place.update!(place_params)
    render json: @place, serializer: REST::PlaceSerializer
  end

  def destroy
    authorize @group, :destroy?

    @group.save!
    render_empty_success
  end

  private

  def load_places
    place_live = current_account.account_general_information.try(:place_live)
    PageSearchService.new.call(
      params[:keyword],
      current_account,
      limit: limit_param(5),
      offset: params[:offset],
      location: true,
      suggest_query: params[:suggest_query],
      category_ids: params[:category_ids],
      place_live: place_live
    )
  end

  def place_params
    params.permit(
      :business_status, :formatted_address,
      :icon, :icon_background_color, :icon_mask_base_uri,
      :name, :permanently_closed, :place_id, :rating, :reference, :user_ratings_total,
      :postal_code,
      :country_code,
      :rank,
      :total_score,
      :phone,
      :website,
      :state,
      :city,
      :street,
      location: [
        :lat,
        :lng,
      ],
      northeast: [
        :lat,
        :lng,
      ],
      southwest: [
        :lat,
        :lng,
      ],
      plus_code: [:compound_code, :global_code],
      photos: [],
      types: [],
      payload: {}
    )
  end
end
