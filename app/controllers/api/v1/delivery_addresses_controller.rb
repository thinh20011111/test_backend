# frozen_string_literal: true

class Api::V1::DeliveryAddressesController < Api::BaseController
  include Authorization
  include RoutingHelper
  include AddressConcern

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :set_delivery_address, only: [:update, :destroy]

  def index
    @delivery_addresses = DeliveryAddress.where(account_id: current_account.id)
    @delivery_addresses = @delivery_addresses.merge(DeliveryAddress.where(address_default: true)) if truthy_param?(:address_default)
    render json: @delivery_addresses, each_serializer: REST::Marketplace::DeliveryAddressSerializer
  end

  def create
    if params[:province_id].present? || params[:district_id].present? || params[:ward_id].present?
      check_address!
    end
    count = DeliveryAddress.where(account_id: current_account.id).pluck(:id).count
    if count > 10
      raise Mastodon::ValidationError, 'Tối đa 10 địa chỉ giao hàng'
    end
    if truthy_param?(:address_default)
      DeliveryAddress.where(account_id: current_account.id).update_all(address_default: false)
    end
    if DeliveryAddress.where(phone_number: delivery_address_params[:phone_number], verify: true).exists?
      @delivery_address = DeliveryAddress.create!(delivery_address_params.merge(account_id: current_account.id, verify: true))
    else
      @delivery_address = DeliveryAddress.create!(delivery_address_params.merge(account_id: current_account.id))
    end
    render json: @delivery_address, serializer: REST::Marketplace::DeliveryAddressSerializer
  end

  def update
    authorize @delivery_address, :update?
    if delivery_address_params[:address_default] == false && @delivery_address.address_default
      raise Mastodon::ValidationError, 'Phải có ít nhất một địa chỉ mặc định'
    end
    if params[:province_id].present? || params[:district_id].present? || params[:ward_id].present?
      check_address!
    end
    if truthy_param?(:address_default) && @delivery_address.address_default == false
      DeliveryAddress.where(account_id: current_account.id).update_all(address_default: false)
    end
  
    if delivery_address_params.key?(:phone_number) && delivery_address_params[:phone_number].present?
      verify_delivery_address = DeliveryAddress.where(phone_number: delivery_address_params[:phone_number], verify: true).exists?
      verify_user = User.where(phone_number: delivery_address_params[:phone_number], verify: true).exists?
      if verify_delivery_address || verify_user
        @params = delivery_address_params.merge(verify: true)
      end
    end
  
    if @params.present?
      @delivery_address.update!(@params)
    else
      @delivery_address.update!(delivery_address_params)
    end
  
    render json: @delivery_address, serializer: REST::Marketplace::DeliveryAddressSerializer
  end

  def destroy
    authorize @delivery_address, :update?
    @delivery_address.destroy!
    render_empty_success
  end

  def list_provinces
    @provinces = Province.where(status: '1').order(province_name: :asc)
    @provinces = @provinces.merge(Province.search_by_title(params[:q])) if params[:q]
    cache_collection_paginated_by_id(
      @provinces,
      Province,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset)
    )
    render json: @provinces, each_serializer: REST::ProvinceSerializer
  end

  def list_districts
    @province = Province.find_by!(id: params[:province_id])
    @districts = District.where(province_id: @province.province_id).where(status: '1').order(district_name: :asc)
    @districts = @districts.merge(District.search_by_title(params[:q])) if params[:q]
    cache_collection_paginated_by_id(
      @districts,
      District,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset)
    )
    render json: @districts, each_serializer: REST::DistrictSerializer
  end

  def list_wards
    @district = District.find_by!(id: params[:district_id].to_i)
    @wards = Ward.where(district_id: @district.district_id).where(status: '1').order(ward_name: :asc)
    @wards = @wards.merge(Ward.search_by_title(params[:q])) if params[:q]
    cache_collection_paginated_by_id(
      @wards,
      Ward,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset)
    )
    render json: @wards, each_serializer: REST::WardSerializer
  end

  private

  def delivery_address_params
    params.permit(:name,
                  :phone_number,
                  :addresses,
                  :detail_addresses,
                  :address_type,
                  :address_default,
                  :province_id,
                  :district_id,
                  :ward_id,
                  :verify,
                  location: [:lat, :lng])
  end

  def set_delivery_address
    @delivery_address = DeliveryAddress.find_by!(id: params[:id])
  end
end
