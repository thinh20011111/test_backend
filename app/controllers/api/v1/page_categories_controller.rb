# frozen_string_literal: true

class Api::V1::PageCategoriesController < Api::BaseController
  DEFAULT_CATEGORY_LIMIT = 10
  def show
    data = ActiveModelSerializers::SerializableResource.new(load_categories, each_serializer: REST::Page::PageCategoriesSerializer)
    render json: data.to_json, content_type: 'application/json'
  end

  private

  def load_categories
    scope = PageCategory.page(1)
    scope = scope.search_by_keyword(params[:keyword]) if params[:keyword]
    scope.per(DEFAULT_CATEGORY_LIMIT)
  end
end
