# frozen_string_literal: true

class Api::V1::LifeEventCategoriesController < Api::BaseController
  before_action :require_user!

  def index
    @lists = LifeEventCategory.where(parent_id: nil).all
    render json: @lists, each_serializer: REST::LifeEventCategorySerializer
  end

end
