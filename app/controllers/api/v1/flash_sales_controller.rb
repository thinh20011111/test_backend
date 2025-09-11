# frozen_string_literal: true
class Api::V1::FlashSalesController < Api::BaseController
  include Authorization
  include RoutingHelper
  before_action :require_user!
  before_action :set_flash_sale, only: [:show, :update, :destroy, :active_flash_sale]

  def index
    @list_flash_sale = cache_collection_paginated_by_id(load_flash_sales,
                                                        FlashSale,
                                                        limit_param(DEFAULT_STATUSES_LIMIT),
                                                        params_slice(:max_id, :since_id, :min_id, :offset))
    render json: @list_flash_sale, adapter: :json, each_serializer: REST::Marketplace::FlashSaleSerializer,
           root: 'data', meta: { total: load_flash_sales.count }
  end

  def show
    render json: @flash_sale, serializer: REST::Marketplace::FlashSaleSerializer
  end

  def create
    @campaign = Campaign.find_by!(id: flash_sale_params[:flash_sale][:campaign_id])
    if @campaign.start_date <= Time.zone.now
      raise Mastodon::ValidationError, 'Không thể tham gia chiến dịch'
    end

    unless @campaign.campaign_type == 'flash_sale'
      raise Mastodon::ValidationError, 'Chiến dịch không hợp lệ'
    end

    page = Page.find_by!(id: flash_sale_params[:flash_sale][:page_id])
    unless page.page_accounts.where(account_id: current_account.id, role: :admin).exists?
      raise Mastodon::NotPermittedError
    end

    if flash_sale_params[:flash_sale][:product_ids].count > 10
      raise Mastodon::ValidationError, 'Bạn chỉ được chọn tối đa 10 sản phẩm cho khung giờ này.'
    end

    product_variant_ids = ProductVariant.where(product_id: flash_sale_params[:flash_sale][:product_ids]).pluck(:id)
    flash_sale_params[:sale_product_variants_attributes]&.each do |variant|
      unless product_variant_ids.include?(variant[:product_variant_id].to_i)
        raise Mastodon::ValidationError, 'Product Variant không hợp lệ'
      end
      @variant = ProductVariant.find_by!(id: variant[:product_variant_id])
      if @variant.inventory_quantity < variant[:sale_quantity].to_i
        raise Mastodon::ValidationError, 'Số lượng sản phẩm không hợp lệ'
      end
    end

    @flash_sale = FlashSale.create!(flash_sale_params[:flash_sale].merge(account_id: current_account.id,
                                                                         status: :upcoming,
                                                                         sale_product_variants_attributes: flash_sale_params[:sale_product_variants_attributes]))
    render json: @flash_sale, serializer: REST::Marketplace::FlashSaleSerializer
  end

  def update
    authorize @flash_sale, :update?
    if @flash_sale.campaign.start_date <= Time.zone.now
      raise Mastodon::ValidationError, 'Không thể cập nhật chiến dịch'
    end

    unless flash_sale_params[:flash_sale][:active]
      @flash_sale.update!(active: false)
      @flash_sale.sale_product_variants.includes(:product_variant).destroy_all
      return render json: @flash_sale, serializer: REST::Marketplace::FlashSaleSerializer
    end

    if flash_sale_params[:flash_sale][:product_ids]&.count > 10
      raise Mastodon::ValidationError, 'Bạn chỉ được chọn tối đa 10 sản phẩm cho khung giờ này.'
    end

    ActiveRecord::Base.transaction do
      old_product_ids = @flash_sale.product_ids - flash_sale_params[:flash_sale][:product_ids]
      old_product_ids&.each do |product_id|
        product_variant_ids = ProductVariant.where(product_id: product_id)
        if product_variant_ids.present?
          SaleProductVariant.where(product_variant_id: product_variant_ids, flash_sale_id: @flash_sale.id).destroy_all
        end
      end

      @flash_sale.update!(product_ids: flash_sale_params[:flash_sale][:product_ids], active: flash_sale_params[:flash_sale][:active])
      product_variant_ids = ProductVariant.where(product_id: flash_sale_params[:flash_sale][:product_ids]).pluck(:id)
      flash_sale_params[:sale_product_variants_attributes]&.each do |variant|
        unless product_variant_ids.include?(variant[:product_variant_id].to_i)
          raise Mastodon::ValidationError, 'Product Variant không hợp lệ'
        end
        @variant = ProductVariant.find_by!(id: variant[:product_variant_id])
        if @variant.inventory_quantity < variant[:sale_quantity]
          raise Mastodon::ValidationError, 'Số lượng sản phẩm không hợp lệ'
        end
        sale_product_variant = SaleProductVariant.where(product_variant_id: variant[:product_variant_id], flash_sale_id: @flash_sale.id).first_or_create
        inventory_quantity = @variant.inventory_quantity.to_i + sale_product_variant.sale_quantity.to_i - variant[:sale_quantity].to_i
        sale_product_variant.update!(sale_price: variant[:sale_price], sale_quantity: variant[:sale_quantity], active: variant[:active])
        @variant.update(inventory_quantity: inventory_quantity)
      end
    end

    render json: @flash_sale, serializer: REST::Marketplace::FlashSaleSerializer
  end

  def destroy
    authorize @flash_sale, :destroy?
    if @flash_sale.campaign.start_date <= Time.zone.now
      raise Mastodon::ValidationError, 'Không thể xoá flash sale'
    end
    @flash_sale.destroy
    render_empty_success
  end

  def products
    flash_sale = FlashSale.find_by!(id: params[:id])
    @products = Product.order(id: :desc).where(is_active: true, id: flash_sale.product_ids)
    @products = cache_collection(@products, Product)

    render json: @products, each_serializer: REST::Product::ProductSerializer
  end

  def active_flash_sale
    authorize @flash_sale, :update?
    if params[:active].present?
      if params[:active] == 'flase' && @flash_sale.campaign.start_date <= Time.zone.now
        raise Mastodon::ValidationError, 'Không thể tắt flash sale'
      end
      @flash_sale.update!(active: params[:active])
    else
      @flash_sale.update!(active: 'true')
    end

    render json: @flash_sale, serializer: REST::Marketplace::FlashSaleSerializer
  end

  private

  def flash_sale_params
    params.permit(
      flash_sale: [
        :campaign_id,
        :page_id,
        :active,
        product_ids: [],
      ],
      sale_product_variants_attributes: [
        :id,
        :product_variant_id,
        :sale_price,
        :sale_quantity,
        :active,
      ]
    )
  end

  def set_flash_sale
    @flash_sale = FlashSale.find_by!(id: params[:id])
  end

  def load_flash_sales
    cached_flash_sales
  end

  def cached_flash_sales
    @flash_sales = FlashSale.order(id: :desc)
    @flash_sales = @flash_sales.merge(FlashSale.where(page_id: params[:page_id])) if params[:page_id]
    @flash_sales = @flash_sales.merge(FlashSale.where(status: params[:status])) if params[:status]
    if params[:start_date].present? && params[:due_date].present?
      start_date = Time.zone.parse(params[:start_date])
      due_date = Time.zone.parse(params[:due_date])
      start_of_start_date = start_date.beginning_of_day
      end_of_due_date = due_date.end_of_day

      @flash_sales = @flash_sales.where(campaign_id: Campaign.where(start_date: start_of_start_date..end_of_due_date).pluck(:id))
    end
    @flash_sales
  end
end
