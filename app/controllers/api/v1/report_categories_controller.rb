# frozen_string_literal: true

class Api::V1::ReportCategoriesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:filters' }, only: [:index, :show]
  before_action -> { doorkeeper_authorize! :write, :'write:filters' }, except: [:index, :show]
  before_action :require_user!
  def index
    @report_categories = cache_collection(load_categories, ReportCategory, [:children])
    render json: @report_categories, each_serializer: REST::ReportCategoryWithChildrenSerializer
  end

  private

  def load_categories
    @categories = if truthy_param?(:product)
                    ReportCategory.where(type_report: 'product')
                  elsif truthy_param?(:music)
                    ReportCategory.where(type_report: 'music')
                  elsif truthy_param?(:shop)
                    ReportCategory.where(type_report: 'shop')
                  else
                    ReportCategory.where(parent_id: nil, type_report: nil)
                  end
  end
end
