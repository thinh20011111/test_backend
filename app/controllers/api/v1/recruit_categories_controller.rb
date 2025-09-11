# frozen_string_literal: true

class Api::V1::RecruitCategoriesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:filters' }, only: [:index, :show]
  before_action -> { doorkeeper_authorize! :write, :'write:filters' }, except: [:index, :show]
  before_action :require_user!
  def index
    render json: cached_results, each_serializer: REST::Recruit::RecruitCategoriesSerializer
  end

  private

  def load_categories
    @categories = RecruitCategory.all
  end

  def cached_results
    cache_collection load_categories, RecruitCategory
  end
end
