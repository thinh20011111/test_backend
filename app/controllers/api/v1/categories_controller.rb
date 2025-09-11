# frozen_string_literal: true

class Api::V1::CategoriesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:filters' }, only: [:index, :show]
  before_action -> { doorkeeper_authorize! :write, :'write:filters' }, except: [:index, :show]
  before_action :require_user!
  def index
    render json: cached_results, each_serializer: REST::CategoriesSerializer
  end

  private

  def load_categories
    @categories = Category.reorder(id: :asc)
    @categories = @categories.merge(Category.search_by_title(params[:keyword])) if params[:keyword].present?
    @categories = @categories.merge(Category.where(category_type: params[:category_type])) if params[:category_type].present?
    @categories = @categories.where.not(text: ["Chơi bài", "Chiêm tinh"])
    @categories
  end

  def cached_results
    cache_collection load_categories, Category
  end
end
