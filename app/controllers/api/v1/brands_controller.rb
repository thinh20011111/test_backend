# frozen_string_literal: true

class Api::V1::BrandsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!, only: [:create, :update, :destroy]
  before_action :set_brand, only: [:show, :update, :destroy]

  def index
    @list_brand = list_brand
    render json: @list_brand, each_serializer: REST::Product::BrandSerializer
  end

  def list_brand_by_product_category
    brands = ProductCategory.find_by!(id: params[:product_category_id])
                            .brands.order(Arel.sql('brand_id = 1 DESC, name ASC'))

    brands = brands.merge(Brand.search_by_title(params[:q])) if params[:q]
    @list_brand = cache_collection_paginated_by_id(brands,
                                                   Brand,
                                                   limit_param(DEFAULT_STATUSES_LIMIT),
                                                   params_slice(:max_id, :since_id, :min_id, :offset))
    render json: @list_brand, each_serializer: REST::Product::BrandSerializer
  end

  def show
    render json: @brand, serializer: REST::Product::BrandSerializer
  end

  def create
    @brand = Brand.create!(brand_params)
    render json: @brand, serializer: REST::Product::BrandSerializer
  end

  def update
    @brand.update!(brand_params)
    render json: @brand, serializer: REST::Product::BrandSerializer
  end

  def destroy
    @brand.destroy!
    render_empty_success
  end

  private

  def brand_params
    params.permit(:name, :icon)
  end

  def set_brand
    @brand = Brand.find_by!(id: params[:id])
  end

  def list_brand
    cached_brands
  end

  def cached_brands
    brands = Brand.order(Arel.sql('id = 1 DESC, name ASC'))
    brands = brands.merge(Brand.search_by_title(params[:q])) if params[:q]

    cache_collection_paginated_by_id(
      brands,
      Brand,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset)
    )
  end
end
