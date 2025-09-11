# frozen_string_literal: true

class Api::V1::Products::ProductVariantsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }
  before_action :require_user!
  before_action :set_product, only: [:update]
  before_action :set_product_variant, only: [:update]

  def update
    authorize @product, :update?

    if params[:image_id].present?
      MediaAttachment.find_by!(account: current_account, id: params[:image_id])
    end
    @product_variant.update!(variant_params)

    render json: @product, serializer: REST::Product::ProductSerializer
  end

  private

  def variant_params
    params.permit(
      :title,
      :price,
      :compare_at_price,
      :image_id,
      :weight,
      :weight_unit,
      :inventory_quantity,
      :old_inventory_quantity
    )
  end

  def set_product_variant
    @product_variant = ProductVariant.find_by!(id: params[:id])
  end

  def set_product
    @product = Product.find_by!(id: params[:product_id])
  end

end
