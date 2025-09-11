# frozen_string_literal: true

class Api::V1::FamilyRelationshipCategoriesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }
  before_action :require_user!

  def index
    @categories = FamilyRelationshipCategory.all
    render json: @categories, each_serializer: REST::FamilyRelationshipCategorySerializer
  end
end
