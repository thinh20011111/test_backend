# frozen_string_literal: true

class Api::V1::TopSearchProductsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!

  def index
    top_search_products = sort_by_count_desc(search_products).take(10).to_h

    render json: top_search_products
  end

  private

  def search_products
    SearchHistory
      .where(entity_type: 'Product', updated_at: 30.days.ago..Time.now.utc)
      .group(:keyword)
      .count
  end

  def sort_by_count_desc(hash)
    hash.sort_by { |_keyword, count| -count }
  end
end
