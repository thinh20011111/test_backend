# frozen_string_literal: true

class Api::V1::RelationshipCategoriesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }
  before_action :require_user!

  def index
    @categories = RelationshipCategory.all
    render json: @categories, each_serializer: REST::RelationshipCategorySerializer
  end
end
