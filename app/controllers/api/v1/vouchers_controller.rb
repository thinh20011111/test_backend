# frozen_string_literal: true
class Api::V1::VouchersController < Api::BaseController
  include Authorization
  include RoutingHelper
  before_action :require_user!
  before_action :set_voucher, only: [:show, :update]
  after_action :set_voucher_to_cache, only: [:create]

  def index
    @list_voucher = cache_collection_paginated_by_id(load_vouchers,
                                                     Voucher,
                                                     limit_param(DEFAULT_STATUSES_LIMIT),
                                                     params_slice(:max_id, :since_id, :min_id, :offset))
    render json: @list_voucher, adapter: :json, each_serializer: REST::Marketplace::VoucherSerializer,
           root: 'data', meta: { total: load_vouchers.count },
           voucher_relationships: VoucherRelationshipsPresenter.new(@list_voucher.pluck(:id), current_account.id)
  end

  def show
    render json: @voucher, serializer: REST::Marketplace::VoucherSerializer
  end

  def create
    if voucher_params[:voucher_type] == 'shipping_voucher' || voucher_params[:voucher_type] == 'emso_voucher'
      raise Mastodon::ValidationError, 'Dữ liệu voucher_type không hợp lệ'
    end
    check_voucher_params!
    @voucher = Voucher.create!(voucher_params.merge(account: current_account))
    render json: @voucher, serializer: REST::Marketplace::VoucherSerializer
  end

  def update
    check_voucher_params!
    if @voucher.start_time <= Time.zone.now
      raise Mastodon::ValidationError, 'Không thể sửa đổi mã giảm giá'
    end
    @voucher.update!(update_voucher_params)
    render json: @voucher, serializer: REST::Marketplace::VoucherSerializer
  end

  private

  def set_voucher_to_cache
    product_variant_ids = ProductVariant.where(product_id: @voucher.product_ids).pluck(:id)
    $redis.pipelined do
      $redis.hsetnx("voucher:#{@voucher.code}", 'used_count', @voucher.used_count)
      $redis.hmset("voucher:#{@voucher.code}",
                          'voucher_id', @voucher.id,
                          'voucher_code', @voucher.code,
                          'usage_quantity', @voucher.usage_quantity,
                          'amount', @voucher.amount,
                          'page_id', @voucher.page_id,
                          'start_time', @voucher.start_time,
                          'end_time', @voucher.end_time,
                          'voucher_type', @voucher.voucher_type,
                          'reward_type', @voucher.reward_type,
                          'discount_type', @voucher.discount_type,
                          'maximum_discount_price', @voucher.maximum_discount_price,
                          'minimum_basket_price', @voucher.minimum_basket_price,
                          'max_distribution_per_buyer', @voucher.max_distribution_per_buyer,
                          'product_ids', product_variant_ids.to_json)
    end
  end

  def voucher_params
    params.permit(:page_id, :title, :code, :start_time, :end_time, :display_voucher_early, :start_save_time, :voucher_type,
                  :reward_type, :discount_type, :amount, :maximum_discount_price, :minimum_basket_price, :usage_quantity, :max_distribution_per_buyer,
                  :display_setting, :applicable_products, product_ids: [])
  end

  def update_voucher_params
    params.permit(:title, :code, :start_time, :end_time, :display_voucher_early, :start_save_time,
                  :discount_type, :amount, :maximum_discount_price, :minimum_basket_price, :usage_quantity, product_ids: [])
  end

  def check_product_ids?(array_a, array_b)
    array_a.all? { |element| array_b.include?(element) }
  end

  def check_voucher_params!
    page = if voucher_params['page_id'].present? && @voucher.blank?
             Page.find_by!(id: voucher_params['page_id'])
           else
             @voucher.page
           end
    if page.present? && page&.present? && page.page_accounts.where(account_id: current_account.id, role: :admin).blank?
      raise Mastodon::ValidationError, 'Tài khoản không hợp lệ'
    end

    product = Product.find_by(page_id: page.id)
    if product.blank?
      raise Mastodon::ValidationError, 'Cửa hàng của bạn chưa có sản phẩm nào. Vui lòng cập nhật trước khi tạo mã giảm giá.'
    end

    if voucher_params['start_time'].present? && Time.zone.parse(voucher_params['start_time']) <= Time.zone.now
      raise Mastodon::ValidationError, 'Vui lòng nhập thời gian bắt đầu muộn hơn thời gian hiện tại.'
    end

    if voucher_params['start_time'].present? && Time.zone.parse(voucher_params['start_time']) > Time.zone.parse(voucher_params['end_time']) - 60.minutes.freeze
      raise Mastodon::ValidationError, 'Chương trình phải kéo dài ít nhất là 1h kể từ khi bắt đầu'
    end

    if @voucher.present? && Time.zone.parse(voucher_params['start_time']) > Time.zone.parse(voucher_params['end_time']) - 60.minutes.freeze
      raise Mastodon::ValidationError, 'Chương trình phải kéo dài ít nhất là 1h kể từ khi bắt đầu'
    end

    if voucher_params['start_save_time'].present? && Time.zone.parse(voucher_params['start_save_time']) > Time.zone.parse(voucher_params['start_time'])
      raise Mastodon::ValidationError, "Chỉ cho phép sớm hơn #{voucher_params['start_save_time']}"
    end

    if voucher_params['amount'].present? && voucher_params['discount_type'] == 'fix_amount' && voucher_params['amount'].to_i > voucher_params['minimum_basket_price'].to_i * 0.7 || voucher_params['discount_type'] == 'by_percentage' && voucher_params['amount'].to_i > 69
      raise Mastodon::ValidationError, 'Mức khuyến mãi không được lớn hơn 69% Giá trị đơn hàng tối thiểu.'
    end

    type_include_product_ids = %w(product_voucher private_voucher live_voucher)
    if type_include_product_ids.include?(voucher_params['voucher_type'])
      all_product = Product.where(page_id: page.id).pluck(:id)
      unless check_product_ids?(voucher_params['product_ids'], all_product)
        raise Mastodon::ValidationError, 'Chỉ được chọn các sản phẩm trong cửa hàng của bạn'
      end
    end
  end

  def set_voucher
    if params[:id].present? && params[:code].blank?
      @voucher = Voucher.find_by(id: params[:id])
    elsif params[:code].present?
      @voucher = Voucher.find_by(code: params[:code])
    end
  end

  def load_vouchers
    cached_vouchers
  end

  def cached_vouchers
    @vouchers = Voucher.order(amount: :desc)
    @vouchers = @vouchers.merge(Voucher.where(page_id: params[:page_id])) if params[:page_id]
    @vouchers = @vouchers.merge(Voucher.where(voucher_type: params[:voucher_type])) if params[:voucher_type]
    @vouchers = @vouchers.merge(Voucher.search_by_code_and_title(params[:q])) if params[:q]
    if params[:time] == 'past'
      @vouchers = @vouchers.merge(Voucher.where(end_time: Time.zone.at(0)..Time.zone.now))
    elsif params[:time] == 'upcoming'
      @vouchers = @vouchers.merge(Voucher.where(start_time: Time.zone.now..DateTime::Infinity.new))
    elsif params[:time] == 'now'
      @vouchers = @vouchers.merge(Voucher.where(start_time: Time.zone.at(0)..Time.zone.now, end_time: Time.zone.now..DateTime::Infinity.new))
    end
    @vouchers
  end
end
