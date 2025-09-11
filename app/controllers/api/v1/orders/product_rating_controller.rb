# frozen_string_literal: true

class Api::V1::Orders::ProductRatingController < Api::BaseController
  include Authorization
  MAX_TIME_RATING = 30.days.freeze

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_order, only: [:index, :create, :update]
  before_action :set_product_rating, only: [:update, :destroy]

  def index
    @list_rating = ProductRating.reorder(id: :desc).where(order_id: @order.id)
    @list_rating = @list_rating.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )

    render json: @list_rating, each_serializer: REST::Product::ProductRatingSerializer
  end

  def create
    if @order.account_id == current_account.id && @order.status == 'finish' && @order.allow_rating
      if check_time_rating?
        raise Mastodon::ValidationError, 'Thời hạn đánh giá là 30 ngày sau khi đơn hàng được xác nhận giao thành công'
      end
      list_rating = []
      rating_params[:rating]&.each do |item|
        if @order.order_items.where(product_variant_id: item[:product_variant_id]).exists?
          @product_variant = ProductVariant.find_by!(id: item[:product_variant_id])
          @product = Product.find_by!(id: @product_variant.product_id)
          @status_rating = PostStatusService.new.call(current_user.account,
                                                      product_id: @product.id,
                                                      media_ids: item[:media_ids],
                                                      text: item[:status],
                                                      post_type: 'rating')

          @product_rating = ProductRating.create!(account_id: current_account.id,
                                                  order_id: @order.id,
                                                  product_id: @product.id,
                                                  page_id: @product.page_id,
                                                  product_variant_id: @product_variant.id,
                                                  rating_point: item[:rating_point],
                                                  comment_id: @status_rating.id)

          list_rating << @product_rating
        else
          raise Mastodon::ValidationError, 'Dữ liệu không hợp lệ'
        end
      end
      @order.update(allow_rating: false)
      render json: list_rating, each_serializer: REST::Product::ProductRatingSerializer
    else
      raise Mastodon::ValidationError, 'Chỉ được đánh giá một lần với mỗi đơn hàng'
    end
  end

  def update
    if check_time_rating?
      raise Mastodon::ValidationError, 'Thời hạn đánh giá là 30 ngày sau khi đơn hàng được xác nhận giao thành công'
    end

    unless @product_rating.allow_update_rating
      raise Mastodon::ValidationError, 'Không thể cập nhật đánh giá'
    end

    if params[:rating_point].present?
      @product_rating.update(rating_point: params[:rating_point])
    end
    @status_rating = Status.find_by!(id: @product_rating.comment_id)
    @status_rating = EditStatusService.new.call(@status_rating, media_ids: params[:media_ids], text: params[:status], params: params)
    @product_rating.update(allow_update_rating: false)
    render json: @product_rating, serializer: REST::Product::ProductRatingSerializer
  end

  def destroy
    @status_rating = Status.find_by!(id: @product_rating.comment_id)
    @product_rating.destroy!
    @status_rating.destroy!
    render_empty_success
  end

  private

  def set_product_rating
    @product_rating = ProductRating.find_by!(id: params[:id], account_id: current_account.id)
  end

  def set_order
    @order = Order.find_by!(id: params[:order_id])
  end

  def rating_params
    params.permit(
      rating: [
        :product_variant_id,
        :status,
        :rating_point,
        media_ids: [],
      ]
    )
  end

  def check_time_rating?
    date = @order[:delivered_time]
    Time.zone.now > date + MAX_TIME_RATING
  end
end
