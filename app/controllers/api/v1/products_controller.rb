# frozen_string_literal: true

class Api::V1::ProductsController < Api::BaseController
  include Authorization
  include RoutingHelper
  include ProductConcern

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :set_product, only: [:show, :update, :list_rating, :response_rating, :destroy]

  def index
    @load_products = load_products
    render json: @load_products, each_serializer: REST::Product::ProductSerializer
  end

  def show
    render json: @product, serializer: REST::Product::ProductSerializer,
           product_relationships: ProductRelationshipsPresenter.new([@product[:id]], current_account.id),
           page_relationships: PageRelationshipsPresenter.new([@product[:page_id]], current_account.id)
  end

  def update
    authorize @product, :update?
    product_variants_id = @product.product_variants.pluck(:id)
    if OrderItem.where(product_variant_id: product_variants_id).exists?
      raise Mastodon::ValidationError, 'Không thể sửa sản phẩm do đã có đơn hàng chứa sản phẩm này, vui lòng tạo sản phẩm mới'
    end
    validate_data_input!

    if params[:product_images].present?
      validate_product_images!
      @product.product_image_attachments.where.not(attachment_id: params[:product_images]).delete_all
      params[:product_images]&.each do |product_image|
        media = MediaAttachment.find_by!(account: current_account, id: product_image)
        @product_image = ProductImageAttachment.where(product: @product, attachment: media).first_or_initialize
        unless @product_image.persisted?
          @product_image.save
        end
      end
    end

    update_params = product_params[:product]
    if params[:product_video].present?
      @product_video = set_product_video_id
      update_params = update_params.merge(product_video: @product_video)
    end
    @product.update!(update_params)
    ProductOption.where(product_id: @product.id).delete_all

    if product_params[:product_options_attributes].blank? && product_params[:product_variants_attributes].present?
      old_product_variant = ProductVariant.where(product_id: @product.id).pluck(:id)
      CartItem.where(product_variant_id: old_product_variant).delete_all
      ProductVariant.where(product_id: @product.id).destroy_all
      product_params[:product_variants_attributes]&.each do |variant|
        ProductVariant.create!(variant.merge(product_id: @product.id))
      end
    else
      product_params[:product_options_attributes]&.each do |option|
        @product_option = ProductOption.where(option.merge(product_id: @product.id)).first_or_create
      end
      variant_params = []
      old_product_variant = ProductVariant.where(product_id: @product.id).pluck(:id)
      CartItem.where(product_variant_id: old_product_variant).delete_all
      ProductVariant.where(product_id: @product.id).destroy_all
      product_params[:product_variants_attributes]&.each do |variant|
        if params[:product_variant_image].present?
          MediaAttachment.find_by!(account: current_account, id: variant[:image_id])
        end
        variant_params << variant.merge(product_id: @product.id)
      end
      ProductVariant.create!(variant_params)
    end

    validate_data_product_attributes!
    product_category = ProductCategory.find_by!(id: @product.product_category_id)
    attribute_informations_array = []
    product_params[:product_attribute_informations_attributes].each do |attribute_information|
      product_attribute = product_category.product_attributes.find_by!(id: attribute_information[:product_attribute_id])
      attribute_informations_array << {
        product: @product,
        product_attribute: product_attribute,
        name: attribute_information[:name],
        value: attribute_information[:value],
        unit: attribute_information[:unit],
      }
    end
    product_attribute_informations = ProductAttributeInformation.create!(attribute_informations_array)
    ProductAttributeInformation.where(product: @product).where.not(id: product_attribute_informations.pluck(:id)).delete_all

    render json: @product, serializer: REST::Product::ProductSerializer
  end

  def list_rating
    @list_rating = ProductRating.reorder(id: :desc).where(product_id: @product.id)
    @list_rating = @list_rating.merge(ProductRating.where(rating_point: params[:rating_point])) if params[:rating_point]
    @list_rating = @list_rating.merge(Status.includes(:media_attachments).where.not(media_attachments: { id: nil })) if truthy_param?(:media_attachments)
    @list_rating = @list_rating.merge(ProductRating.includes(:comment).where.not(comment: { text: '' })) if truthy_param?(:content)
    count = @list_rating.size

    @list_rating = cache_collection_paginated_by_id(@list_rating,
                                                    ProductRating,
                                                    limit_param(DEFAULT_STATUSES_LIMIT),
                                                    params_slice(:max_id, :since_id, :min_id, :offset))

    render json: @list_rating, adapter: :json, each_serializer: REST::Product::ProductRatingSerializer,
           root: 'data', meta: { total: count }
  end

  def response_rating
    authorize @product, :update?
    @rating = Status.find_by!(id: params[:in_reply_to_id])

    if @rating.replies_total.zero?
      @response_rating = PostStatusService.new.call(current_account,
                                                    product_id: @product.id,
                                                    text: params[:status],
                                                    thread: @rating,
                                                    visibility: 'public',
                                                    post_type: 'rating')
      render json: @response_rating, serializer: REST::StatusSerializer
    else
      raise Mastodon::ValidationError, 'Không thể phản hồi đánh giá'
    end
  end

  def list_page_categories
    product_counts_by_category = Product.where(page_id: params[:page_id])
                                        .group(:product_category_id)
                                        .count

    render json: product_counts_by_category, serializer: REST::Marketplace::ProductCategorySerializer
  end

  def follow_products
    params[:product_ids]&.each do |product_id|
      @product_follower = ProductFollower.where(product_id: product_id, account_id: current_account.id).first_or_initialize
      unless @product_follower.persisted?
        @product_follower.save
      end
    end

    render_empty_success
  end

  def destroy
    authorize @product, :update?
    product_variants_id = @product.product_variants.pluck(:id)
    if OrderItem.where(product_variant_id: product_variants_id).exists?
      raise Mastodon::ValidationError, 'Không thể xóa sản phẩm do đã có đơn hàng chứa sản phẩm này'
    end
    @product.destroy!
    render_empty_success
  end

  def products_flash_sale_now
    campaign = Campaign.find_by(status: 'now', campaign_type: :flash_sale, start_date: Time.zone.at(0)..Time.zone.now, due_date: Time.zone.now..DateTime::Infinity.new)
    if campaign.blank?
      return []
    end
    products = Product.where(id: campaign.flash_sales.where(active: true).pluck(:product_ids).flatten.compact.uniq)
    @products = cache_collection_paginated_by_id(products,
                                                 Product,
                                                 limit_param(DEFAULT_STATUSES_LIMIT),
                                                 params_slice(:max_id, :since_id, :min_id, :offset))
    render json: @products, each_serializer: REST::Product::ProductSerializer
  end

  private

  def validate_product_images!
    if params[:product_images].count >= 10
      raise Mastodon::ValidationError, 'Số lượng hình ảnh không được vượt quá 10'
    end
  end

  def product_params
    params.permit(
      product: [
        :title,
        :product_category_id,
        :description,
        :brand_id,
        :page_id,
        :size_chart_id,
        :visibility,
        :weight_package,
        :length_package,
        :width_package,
        :height_package,
        :pre_order,
        :condition,
        :days_to_ship,
        location: [:lat, :lng],
      ],
      product_options_attributes: [
        :id,
        :name,
        :position,
        values: [],
      ],
      product_variants_attributes: [
        :id,
        :title,
        :price,
        :compare_at_price,
        :sku,
        :position,
        :option1,
        :option2,
        :image_id,
        :weight,
        :weight_unit,
        :inventory_quantity,
        :old_inventory_quantity,
        :requires_shipping,
      ],
      product_attribute_informations_attributes: [
        :id,
        :product_attribute_id,
        :name,
        :unit,
        value: [],
      ]
    )
  end

  def set_product_video_id
    if params[:product_video].present?
      media = MediaAttachment.find_by!(account: current_account, id: params[:product_video])
      if media.file.meta['original']['duration'] > 60
        media.destroy!
        raise Mastodon::ValidationError, 'Thời lượng video tối đa là 1 phút'
      end
      media
    end
  end

  def set_product
    @product = Product.find_by!(id: params[:id])
  end

  def load_products
    cached_products
  end

  def cached_products
    @products = Product.order(id: :desc).where(is_active: true)
    @products = @products.merge(Product.search_by_title(params[:q])) if params[:q]
    @products = @products.merge(Product.includes(:product_follower).where(product_follower: { account_id: current_account.id })) if truthy_param?(:following)
    @products = @products.merge(Product.where(account_id: current_account.id)) if truthy_param?(:only_current_user)
    @products = @products.merge(Product.where.not(account_id: current_account.id)) if truthy_param?(:exclude_current_user)
    @products = @products.reorder(sold: :desc) if truthy_param?(:sold)
    @products = @products.reorder(rating: :desc, followers_count: :desc) if truthy_param?(:popular)
    @products = @products.merge(Product.includes(:product_variants).reorder('product_variants.price ASC')) if truthy_param?(:min_to_max)
    @products = @products.merge(Product.includes(:product_variants).reorder('product_variants.price DESC')) if truthy_param?(:max_to_min)
    @products = @products.merge(Product.where(page_id: params[:page_id])) if params[:page_id]
    @products = @products.merge(Product.where(visibility: params[:visibility])) if params[:visibility]

    if params[:product_category_id].present?
      product_category = ProductCategory.find_by!(id: params[:product_category_id])
      category = ProductCategory.all_subcategories_ids(product_category.id)
      @products = @products.merge(Product.where(product_category_id: category))
    end

    cache_collection_paginated_by_id(
      @products,
      Product,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id)
    )
  end
end
