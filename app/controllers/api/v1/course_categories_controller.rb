# frozen_string_literal: true

class Api::V1::CourseCategoriesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:filters' }, only: [:index, :show]
  before_action -> { doorkeeper_authorize! :write, :'write:filters' }, except: [:index, :show]
  before_action :require_user!
  def index
    render json: load_categories, each_serializer: REST::Course::CourseCategoriesSerializer
  end

  private

  def load_categories
    @categories = CourseCategory.includes(subcategories: [:subcategories]).reorder(id: :asc).where(parent_category_id: nil)
  end

  def cached_results
    cache_collection load_categories, CourseCategory
  end
end
