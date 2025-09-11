# frozen_string_literal: true

class Api::V1::ProductKeywordsController < Api::BaseController
  include Authorization

  RESULTS_LIMIT = 3

  before_action -> { doorkeeper_authorize! :read, :'read:search' }
  before_action :require_user!

  def index
    data = ProductKeywordSearchService.new.call(
      params[:q],
      limit_param(RESULTS_LIMIT)
    )

    render json: data
  end

  def product_category_search
    data = ProductKeywordSearchService.new.call(
      params[:q],
      limit_param(RESULTS_LIMIT),
      has_category: true
    )
   
    categories = ProductCategory.where(id: data.pluck(:product_category_id), has_children: false).to_a
    
    parents = ProductCategory.where(id: categories.pluck(:parent_tree).flatten.uniq).select(:id, :text, :parent_category_id)
   
    render json: categories, each_serializer: REST::Product::ProductSearchCategoriesSerializer, parents: parents
  end
end
