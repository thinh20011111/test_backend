# frozen_string_literal: true

class Api::V1::ProductSearchController < Api::BaseController
  include Authorization

  RESULTS_LIMIT = 10

  before_action -> { doorkeeper_authorize! :read, :'read:search' }
  before_action :require_user!

  def index
    render json: cached_results, each_serializer: REST::Product::ProductSearchSerializer
  end

  def search_pages
    @pages = Page.where(id: search_results.pluck(:page_id).uniq)
    count = @pages.size
    @pages = cache_collection_paginated_by_id(@pages,
                                              Page,
                                              limit_param(DEFAULT_STATUSES_LIMIT),
                                              params_slice(:max_id, :since_id, :min_id, :offset))
    render json: @pages, adapter: :json, each_serializer: REST::Lightweight::PageSerializer,
           root: 'data', meta: { total: count }
  end

  def product_search_histories
    product_search_histories = ProductSearchHistory.order(id: :desc).where(account_id: current_account.id).select(:id, :search_params).limit(10)
    render json: product_search_histories
  end

  private

  def search_results
    ProductSearchService.new.call(
      params[:q],
      current_account,
      limit_param(RESULTS_LIMIT),
      search_params.merge(resolve: truthy_param?(:resolve),
                          exclude_unreviewed: truthy_param?(:exclude_unreviewed),
                          product_category_id: params[:product_category_id],
                          brand: params[:brand],
                          min_price: params[:min_price],
                          max_price: params[:max_price],
                          province_id: params[:province_id],
                          sort_by: params[:sort_by])
    )
  end

  def search_params
    params.permit(:category, :offset, :min_id, :max_id, :limit)
  end

  def cached_results
    cache_collection search_results, Product
  end
end
