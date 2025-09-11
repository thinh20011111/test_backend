# frozen_string_literal: true
class Api::V1::RefundRequestsController < Api::BaseController
  include Authorization
  include RoutingHelper
  before_action :require_user!
  before_action :set_refund_request, only: [:show, :update, :destroy]

  def index
    @list_refund_request = cache_collection(load_refund_requests,
                                                            RefundRequest,
                                                          )
    render json: @list_refund_request, adapter: :json, each_serializer: REST::Marketplace::RefundRequestSerializer,
           root: 'data', meta: { total: load_refund_requests.count }
  end

  def show
    if (current_account.id == @refund_request.account_id) || (authorize @refund_request.order.page, :update?)
      render json: @refund_request, serializer: REST::Marketplace::RefundRequestSerializer
    else
      raise Mastodon::NotPermittedError
    end
  end

  def create
    @order = Order.find_by!(id: refund_request_params[:order_id])
    unless current_account.id == @order.account_id && @order.status == 'delivered'
      raise Mastodon::NotPermittedError
    end

    if params[:media_id].present?
      @media = set_media
    end
    if params[:image_1_id].present?
      @image_1 = set_image(params[:image_1_id])
    end
    if params[:image_2_id].present?
      @image_2 = set_image(params[:image_2_id])
    end
    if params[:image_3_id].present?
      @image_3 = set_image(params[:image_3_id])
    end

    @refund_request = RefundRequest.create!(refund_request_params.merge(account_id: current_account.id,
                                                                        status: 'pending',
                                                                        shop_comfirm: 'waiting',
                                                                        media: @media,
                                                                        image_1: @image_1,
                                                                        image_2: @image_2,
                                                                        image_3: @image_3))

    render json: @refund_request, serializer: REST::Marketplace::RefundRequestSerializer
  end

  def update
    unless @refund_request.status == 'pending'
      raise Mastodon::ValidationError, 'Yêu cầu đã được xử lý'
    end

    if authorize @refund_request.order.page, :update?
      @refund_request.update!(shop_comfirm: params[:shop_comfirm], shop_description: params[:shop_description])
    elsif current_account.id == @refund_request.account_id
      if params[:media_id].present?
        @media = set_media
      end
      if params[:image_1_id].present?
        @image_1 = set_image(params[:image_1_id])
      end
      if params[:image_2_id].present?
        @image_2 = set_image(params[:image_2_id])
      end
      if params[:image_3_id].present?
        @image_3 = set_image(params[:image_3_id])
      end

      @refund_request.update!(buyer_description: params[:buyer_description],
                              media: @media,
                              image_1: @image_1,
                              image_2: @image_2,
                              image_3: @image_3
                             )
    end
    render json: @refund_request, serializer: REST::Marketplace::RefundRequestSerializer
  end

  def destroy
    if current_account.id == @refund_request.account_id || @refund_request.status == 'pending'
      @refund_request.destroy!
      render_empty_success
    else
      raise Mastodon::ValidationError, 'Không thể xóa yêu cầu đã được xử lý'
    end
  end

  private

  def refund_request_params
    params.permit(
      :order_id,
      :buyer_description
    )
  end

  def set_refund_request
    @refund_request = RefundRequest.find_by!(id: params[:id])
  end

  def load_refund_requests
    cached_refund_requests
  end

  def cached_refund_requests
    @refund_requests = RefundRequest.order(id: :desc)
    @refund_requests = @refund_requests.joins(:order).where(order: { page_id: params[:page_id] }) if params[:page_id]
    @refund_requests = @refund_requests.merge(RefundRequest.where(account_id: current_account.id)) if truthy_param?(:only_current_user)
    @refund_requests = @refund_requests.merge(RefundRequest.where(status: params[:status])) if params[:status]
    @refund_requests
  end

  def set_image(image_id)
    if image_id.present?
      media = MediaAttachment.find_by!(account: current_account, id: image_id)
      image_url = full_asset_url(media.file.url(:original))
      media.update!(show_url: image_url)
      media
    end
  end

  def set_media
    if params[:media_id].present?
      media = MediaAttachment.find_by!(account: current_account, id: params[:media_id])
      if media.file.meta['original']['duration'] > 180
        media.destroy!
        raise Mastodon::ValidationError, 'Thời lượng video tối đa là 3 phút'
      end
      media.update!(attachment_linked: true)
      media
    end
  end
end
