# frozen_string_literal: true

class Api::V1::FeedbackCategoriesController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!

  def index
    render json: load_categories, each_serializer: REST::FeedbackCategorySerializer
  end

  private

  def load_categories
    @categories = FeedbackCategory.reorder(id: :asc)
  end

  def cached_results
    cache_collection load_categories, FeedbackCategory
  end
end
