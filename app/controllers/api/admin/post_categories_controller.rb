# frozen_string_literal: true

class Api::Admin::PostCategoriesController < Api::BaseController
    # before_action -> { doorkeeper_authorize! :read, :'read:filters' }, only: [:index, :show]
    # before_action -> { doorkeeper_authorize! :write, :'write:filters' }, except: [:index, :show]
    # before_action :require_user!
    def index
        render json: load_categories, each_serializer: REST::PostCategoriesSerializer
    end
    private

    def load_categories
        @categories = PostCategory.includes(subcategories: [:subcategories]).reorder(id: :asc).where(parent_id: nil)
    end
end