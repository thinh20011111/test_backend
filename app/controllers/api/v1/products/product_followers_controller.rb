# frozen_string_literal: true

class Api::V1::Products::ProductFollowersController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_product
  before_action :set_product_follower, only: [:destroy]

  def index
    @product_follower = list_follower
    render json: @product_follower, each_serializer: REST::Product::ProductFollowerSerializer
  end

  def create
    @product_follower = ProductFollower.where(product_id: @product.id, account_id: current_account.id).first_or_initialize
    unless @product_follower.persisted?
      @product_follower.save
    end
    render_empty_success
  end

  def destroy
    @product_follower.destroy!
    render_empty_success
  end

  private

  def set_product
    @product = Product.find_by!(id: params[:product_id])
  end

  def set_product_follower
    @product_follower = ProductFollower.find_by!(product_id: @product.id, account_id: current_account.id)
  end

  def list_follower
    @product_follower = ProductFollower.where(product_id: @product.id)
    @product_follower.order(id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end
end
