# frozen_string_literal: true

class Api::V1::ShoppingCartsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :set_product_variant, only: [:create, :update]
  before_action :set_shopping_carts

  def index
    @shopping_carts = @shopping_carts.cart_items.joins(:page).includes(:product_variant)
                                     .select('pages.title, pages.avatar_id, pages.username, cart_items.page_id, cart_items.id, cart_items.quantity, cart_items.product_variant_id, cart_items.updated_at')
                                     .order('cart_items.updated_at DESC')
                                     .group_by { |page| page&.page_id }

    render json: @shopping_carts, serializer: REST::Marketplace::ItemShoppingCartSerializer
  end

  def create
    if @product_variant.inventory_quantity < params[:quantity].to_i
      raise Mastodon::ValidationError, 'Không đủ sản phẩm'
    end
    cart_item = CartItem.find_by(product_variant: @product_variant, shopping_cart_id: @shopping_carts.id)
    if cart_item.present?
      cart_item&.increment!(:quantity, params[:quantity].to_i)
      cart_item.update(updated_at: Time.now.utc)
    else
      CartItem.create!(shopping_cart_id: @shopping_carts.id,
                       quantity: params[:quantity],
                       product_variant_id: @product_variant.id,
                       page_id: @product_variant.product.page_id)
    end
    @shopping_carts.update!(product_count: @shopping_carts.cart_items.to_a.count)
    render_empty_success
  end

  def update
    if params[:cart_item_id].present? && params[:product_variant_id].present?
      product_variant_ids = @product_variant.product.product_variants.pluck(:id)
      unless product_variant_ids.include?(params[:product_variant_id].to_i)
        raise Mastodon::ValidationError, 'Sản phẩm không hợp lệ. Vui lòng thử lại'
      end
      cart_item = CartItem.find_by!(id: params[:cart_item_id])
      cart_item.update!(product_variant_id: @product_variant.id)
    elsif params[:product_variant_id].present? && params[:quantity].present?
      cart_item = CartItem.find_by!(product_variant_id: @product_variant.id, shopping_cart_id: @shopping_carts.id)
      cart_item.update!(quantity: params[:quantity])
    end
    render json: cart_item
  end

  def count_product_in_shopping_carts
    count_products = @shopping_carts.cart_items.distinct.count(:product_variant_id)
    render json: { "count_products": count_products }
  end

  def destroy
    CartItem.where(shopping_cart_id: @shopping_carts.id, product_variant_id: params[:product_variant_id]).destroy_all
    @shopping_carts.update!(product_count: @shopping_carts.cart_items.count)
    render_empty_success
  end

  private

  def set_shopping_carts
    @shopping_carts = ShoppingCart.where(account: current_account).first_or_create!
  end

  def set_product_variant
    @product_variant = ProductVariant.find_by!(id: params[:product_variant_id])
  end
end
