# frozen_string_literal: true

class Api::V1::ProductManagementsController < Api::BaseController
  include Authorization
  include RoutingHelper
  include ProductConcern

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :set_product, only: [:show, :update, :list_rating, :response_rating, :destroy]

  def index
    count = load_products.count
    @products = cache_collection_paginated_by_id(load_products,
                                                 Product,
                                                 limit_param(DEFAULT_STATUSES_LIMIT),
                                                 params_slice(:max_id, :since_id, :min_id, :offset))
    render json: @products, adapter: :json, each_serializer: REST::Product::ProductSerializer,
           root: 'data', meta: { total: count }
  end

  def show
    render json: @product, serializer: REST::Product::ProductSerializer,
           product_relationships: ProductRelationshipsPresenter.new([@product[:id]], current_account.id),
           page_relationships: PageRelationshipsPresenter.new([@product[:page_id]], current_account.id)
  end

  def create
    unless current_account.identity_verification
      raise Mastodon::ValidationError, 'Tài khoản của bạn chưa được xác minh danh tính. Vui lòng cập nhật trước khi tạo sản phẩm'
    end

    page = Page.find_by!(id: product_params[:product][:page_id])
    if page.page_accounts.where(account_id: current_account.id, role: :admin).blank?
      raise Mastodon::ValidationError, 'Tài khoản không hợp lệ'
    elsif page.province_id.blank? || page.district_id.blank? || page.ward_id.blank?
      raise Mastodon::ValidationError, 'Trang bán hàng thiếu địa chỉ, Vui lòng cập nhật trước khi tạo sản phẩm'
    end

    validate_data_input!
    validate_product_images!

    @product_video = set_product_video_id
    image_attachment = []
    params[:product_images]&.each do |product_image|
      media = MediaAttachment.find_by!(account: current_account, id: product_image)
      image_attachment << { attachment: media }
    end

    product_variants_attributes = product_params[:product_variants_attributes]
    product_variants_attributes&.each do |product_variant|
      if product_variant[:image_id].blank?
        product_variant[:image_id] = params[:product_images].first
      end
    end

    validate_data_product_attributes!
    product_attribute_informations_attributes = product_params[:product_attribute_informations_attributes]

    @product = if product_params[:product_options_attributes].blank?
                 Product.create!(product_params[:product].merge(account_id: current_account.id,
                                                                product_video: @product_video,
                                                                product_variants_attributes: product_variants_attributes,
                                                                product_image_attachments_attributes: image_attachment,
                                                                product_attribute_informations_attributes: product_attribute_informations_attributes))
               else
                 Product.create!(product_params[:product].merge(account_id: current_account.id,
                                                                product_video: @product_video,
                                                                product_options_attributes: product_params[:product_options_attributes],
                                                                product_variants_attributes: product_variants_attributes,
                                                                product_image_attachments_attributes: image_attachment,
                                                                product_attribute_informations_attributes: product_attribute_informations_attributes))
               end

    render json: @product, serializer: REST::Product::ProductSerializer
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
    if params[:product_video] != @product.product_video_id
      @product_video = set_product_video_id
      update_params = if @product_video.present?
                        update_params.merge(product_video: @product_video)
                      else
                        update_params.merge(product_video: nil)
                      end
    else
      true
    end
    @product.update!(update_params)
    if product_params[:product_variants_attributes].present?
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
    end

    if product_params[:product_attribute_informations_attributes].present?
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
    end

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

  def destroy
    authorize @product, :update?
    product_variants_id = @product.product_variants.pluck(:id)
    if OrderItem.where(product_variant_id: product_variants_id).exists?
      raise Mastodon::ValidationError, 'Không thể xóa sản phẩm do đã có đơn hàng chứa sản phẩm này'
    end
    @product.destroy!
    render_empty_success
  end

  # remove products which chosen and not existed in any order
  def remove_products
    products_id = params[:product_params][:products_id][:ids]
    @products = Product.where(id: products_id)
    if @products.pluck(:page_id).uniq.count == 1
      authorize @products[0], :update?
      product_variants_id = ProductVariant.where(product_id: products_id).pluck(:id)
      if OrderItem.where(product_variant_id: product_variants_id).exists?
        render json: {
          message: 'Không thể xóa do sản phẩm đã được đặt !',
        }, status: 422
      else
        CartItem.where(product_variant_id: product_variants_id).delete_all
        Product.where(id: products_id).destroy_all
        render_empty_success
      end
    else
      render json: {
        message: 'Bạn không có quyền xóa sản phẩm này !',
      }, status: 401
    end
  end

  def unvisibility_products
    products_id = params[:product_params][:products_id][:ids]
    @products = Product.where(id: products_id)
    if @products.pluck(:page_id).uniq.count == 1
      authorize @products[0], :update?
      Product.where(id: products_id).update_all(visibility: :private)
      render_empty_success
    else
      render json: {
        message: 'Bạn không có quyền ẩn sản phẩm này !',
      }, status: 401
    end
  end

  private

  def validate_product_images!
    if params[:product_images].blank?
      raise Mastodon::ValidationError, 'Thiếu hình ảnh sản phẩm'
    elsif params[:product_images].present? && params[:product_images].count >= 10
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
        :is_active,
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
      products_id: [
        ids: [],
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
    @products = Product.order(id: :desc)
    @products = @products.merge(Product.search_by_title(params[:q])) if params[:q]
    @products = @products.merge(Product.includes(:product_follower).where(product_follower: { account_id: current_account.id })) if truthy_param?(:following)
    @products = @products.merge(Product.where(account_id: current_account.id)) if truthy_param?(:only_current_user)
    @products = @products.merge(Product.where.not(account_id: current_account.id)) if truthy_param?(:exclude_current_user)
    @products = @products.reorder(sold: :desc) if truthy_param?(:sold)
    @products = @products.merge(Product.where('sold >= ?', params[:min_sales].to_i)) if params[:min_sales].present?
    @products = @products.merge(Product.where('sold <= ?', params[:max_sales].to_i)) if params[:max_sales].present?
    @products = @products.merge(Product.includes(:product_variants).reorder('product_variants.price ASC')) if truthy_param?(:min_to_max)
    @products = @products.merge(Product.includes(:product_variants).reorder('product_variants.price DESC')) if truthy_param?(:max_to_min)
    @products = @products.merge(Product.where(page_id: params[:page_id])) if params[:page_id]
    @products = @products.merge(Product.where(visibility: params[:visibility])) if params[:visibility]
    if truthy_param?(:bundle_deal) && params[:page_id].present? && params[:start_time].present? && params[:end_time].present?
      start_time = Time.zone.parse(params[:start_time])
      end_time = Time.zone.parse(params[:end_time])
      if start_time > end_time
        raise Mastodon::ValidationError, 'Thời gian không hợp lệ'
      end

      @products = @products.where(page_id: params[:page_id]).where.not(id: BundleDeal.where(page_id: params[:page_id],
                                                                                            status: %w(upcoming now),
                                                                                            start_time: Time.zone.at(0)..end_time,
                                                                                            end_time: start_time..DateTime::Infinity.new)
                                                                                     .pluck(:product_ids)
                                                                                     .flatten
                                                                                     .compact
                                                                                     .uniq)
    end

    if params[:is_active].present?
      @products = @products.merge(Product.where(is_active: params[:is_active]))
    end

    if params[:sku].present?
      product_id = ProductVariant.where(sku: params[:sku]).select(:product_id)
      @products = @products.merge(Product.where(id: product_id))
    end

    if params[:product_category_id].present?
      product_category = ProductCategory.find_by!(id: params[:product_category_id])
      category = ProductCategory.all_subcategories_ids(product_category.id)
      @products = @products.merge(Product.where(product_category_id: category))
    end

    if params[:sort_by].present?
      if params[:sort_by] == 'top_sales'
        @products = @products.reorder(sold: :desc)
      elsif params[:sort_by] == 'low_to_high'
        @products = @products.merge(Product.includes(:product_variants).reorder('product_variants.price ASC'))
      elsif params[:sort_by] == 'high_to_low'
        @products = @products.merge(Product.includes(:product_variants).reorder('product_variants.price DESC'))
      end
    end
    @products
  end
end
