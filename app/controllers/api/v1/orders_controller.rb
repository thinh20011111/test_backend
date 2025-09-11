# frozen_string_literal: true

class Api::V1::OrdersController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :set_order, only: [:show, :payment_order, :update, :verify_delivered, :destroy]

  def index
    @list_order = list_order
    render json: @list_order, each_serializer: REST::Marketplace::OrderSerializer
  end

  def show
    authorize @order, :show?
    render json: @order, serializer: REST::Marketplace::OrderSerializer
  end

  def create
    @shopping_carts = ShoppingCart.where(account: current_account).first_or_create!
    list_order = []

    ActiveRecord::Base.transaction do
      list_order = order_params[:order_items_attributes]&.map do |order_item|
        subtotal, product_variant_ids = process_order_items(order_item[:items])
        subtotal = apply_shop_vouchers(order_item, subtotal, product_variant_ids) if order_item[:shop_voucher].present?
        process_cart_items(order_item[:items], current_account)
        order_total = subtotal + order_item[:delivery_fee].to_f
        create_order(order_params[:order], order_item, subtotal, order_total, order_item[:delivery_fee].to_f)
      end

      totals = list_order.pluck(:subtotal, :delivery_fee).transpose.map(&:sum)
      sum_subtotal = totals[0]
      sum_delivery_fee = totals[1]
      subtotal, delivery_fee = apply_vouchers(sum_subtotal, order_params[:order][:emso_voucher], sum_delivery_fee, order_params[:order][:shipping_voucher])
      if delivery_fee.to_f.negative?
        delivery_fee = 0
      end

      if list_order.size == 1
        list_order.first.update!(subtotal: subtotal, delivery_fee: delivery_fee, order_total: subtotal + delivery_fee)
        render json: list_order.first, serializer: REST::Marketplace::OrderSerializer
      else
        parent_order = Order.create!(order_params[:order].merge(account_id: current_account.id,
                                                                subtotal: subtotal,
                                                                order_total: subtotal + delivery_fee.to_f,
                                                                delivery_fee: delivery_fee,
                                                                status: :pending,
                                                                payment_status: :unpaid))
        Order.where(id: list_order.map(&:id)).update_all(parent_order_id: parent_order.id)
        render json: parent_order, serializer: REST::Marketplace::OrderSerializer
      end
    end
  end

  def count_orders
    orders_by_status = Order.where(account_id: current_account.id)
                            .group(:status)
                            .count

    pending_count = (orders_by_status['pending'] || 0) + (orders_by_status['order_confirmed'] || 0)
    transport_count = (orders_by_status['wait_shipping_units'] || 0) + (orders_by_status['shipping_units_picked_up'] || 0)
    shipping_count = (orders_by_status['shipping'] || 0) + (orders_by_status['delivered'] || 0)
    finish_count = orders_by_status['finish'] || 0
    cancelled_count = orders_by_status['cancelled'] || 0
    return_count = orders_by_status['return'] || 0

    render json: {
      pending_count: pending_count,
      transport_count: transport_count,
      shipping_count: shipping_count,
      finish_count: finish_count,
      cancelled_count: cancelled_count,
      return_count: return_count,
    }
  end

  def list_cancel_reasons
    render json: load_reasons, each_serializer: REST::Marketplace::CancelReasonSerializer
  end

  def update
    if params[:shipping_method_id].present? && current_account.id == @order.account_id && @order.status == 'pending' && @order.payment_status == 'unpaid'
      @order.update!(shipping_method_id: params[:shipping_method_id])
    else
      authorize @order, :update?
      if params[:seller_note].present?
        @order.update!(seller_note: params[:seller_note])
      end
      if @order.status == 'pending' && params[:status] == 'order_confirmed'
        @order.update!(status: :order_confirmed)
      elsif @order.status == 'order_confirmed' && params[:status] == 'wait_shipping_units'
        @order.update!(status: :wait_shipping_units)
      elsif @order.status == 'wait_shipping_units' && params[:status] == 'shipping_units_picked_up'
        @order.update!(status: :shipping_units_picked_up, shipping_time: Time.now.utc)
      elsif @order.status == 'shipping_units_picked_up' && params[:status] == 'shipping'
        @order.update!(status: :shipping)
      elsif @order.status == 'shipping' && params[:status] == 'delivered'
        @order.update!(status: :delivered, delivered_time: Time.now.utc)
        if @order.shipping_method_id == 'COD'
          @order.update!(payment_status: :paid)
          @order.order_items&.each do |order_item|
            @product_variant = ProductVariant.find_by!(id: order_item[:product_variant_id])
            @product = Product.find_by!(id: @product_variant.product_id)
            @product&.increment!(:sold, order_item[:quantity])
          end
        end
        if @order.parent_order_id.present? && @order.parent_order.child_orders.all? { |item| item.status == 'delivered' }
          @order.parent_order.update(status: 'delivered')
        end
      end
    end
    render json: @order, serializer: REST::Marketplace::OrderSerializer
  end

  def verify_delivered
    if @order.account_id == current_account.id
      if @order.status == 'delivered' && @order.payment_status == 'paid' && params[:status] == 'finish'
        @order.update!(status: :finish, finish_time: Time.now.utc)
      end
      render json: @order, serializer: REST::Marketplace::OrderSerializer
    else
      raise Mastodon::NotPermittedError
    end
  end

  def destroy
    if @order.account_id == current_account.id && @order.status == 'pending' && Time.zone.now < @order.created_at + 1.day.freeze
      @order.update!(status: :cancelled, cancel_reason_id: params[:cancel_reason], cancelled_time: Time.now.utc)
      @order.order_items&.each do |order_item|
        @product_variant = ProductVariant.find_by!(id: order_item[:product_variant_id])
        @product_variant&.increment!(:inventory_quantity, order_item[:quantity])
      end
      render_empty_success
    elsif @order.page.page_accounts.where(account_id: current_account.id, role: :admin).exists? && (@order.status == 'pending' || @order.status == 'order_confirmed')
      @order.update!(status: :cancelled, cancel_reason_id: params[:cancel_reason])
      @order.order_items&.each do |order_item|
        @product_variant = ProductVariant.find_by!(id: order_item[:product_variant_id])
        @product_variant&.increment!(:inventory_quantity, order_item[:quantity])
      end
      render_empty_success
    else
      raise Mastodon::ValidationError, 'Không thể hủy đơn hàng'
    end
  end

  private

  def process_order_items(items)
    subtotal = 0
    product_variant_ids = []

    items&.each do |item|
      product_variant_ids << item[:product_variant_id]
      product_variant_hash = get_product_variant_information(item)
      variant_price        = product_variant_hash['price'].to_f
      sale_quantity        = product_variant_hash['sale_quantity']
      sale_price           = product_variant_hash['sale_price']

      $redis.watch("product_variant:#{item[:product_variant_id]}")
      if sale_quantity.present? && sale_price.present?
        sale_quantity = $redis.hget("product_variant:#{item[:product_variant_id]}", 'sale_quantity').to_i

        if sale_quantity.zero?
          product_variant = ProductVariant.find_by!(id: item[:product_variant_id])
          product_variant.update!(sale_price: nil, sale_quantity: nil)
          $redis.multi do
            $redis.hdel("product_variant:#{id}", 'sale_quantity')
            $redis.hdel("product_variant:#{id}", 'inventory_quantity')
          end
          raise Mastodon::ValidationError, 'Số lượng sản phẩm giảm giá đã bán hết'
        end

        if sale_quantity < item[:quantity].to_i
          raise Mastodon::ValidationError, "Số lượng sản phẩm giảm giá không đủ, còn #{sale_quantity} sản phẩm"
        end
        price = sale_price
      else
        inventory_quantity_variant = $redis.hget("product_variant:#{item[:product_variant_id]}", 'inventory_quantity').to_i
        if inventory_quantity_variant < item[:quantity].to_i
          raise Mastodon::ValidationError, 'Số lượng sản phẩm không đủ'
        end
        price = variant_price
      end
      $redis.unwatch

      subtotal += price.to_f * item[:quantity].to_f

      product = Product.find_by!(id: ProductVariant.find_by!(id: item[:product_variant_id]).product_id)
      bundle_deal = product.bundle_deal

      if bundle_deal.present?
        tier = nil
        bundle_deal_tiers = [bundle_deal.tier_1, bundle_deal.tier_2, bundle_deal.tier_3]

        bundle_deal_tiers.each do |bundle_tier|
          if item[:quantity].to_i == bundle_tier&.first.to_i
            tier = bundle_tier
            break
          end
        end

        if tier.present?
          case bundle_deal.bundle_deal_type
          when 'percentage_off'
            subtotal *= (100 - tier.second.to_f)
          when 'fixed_amount_off'
            subtotal -= tier.second.to_f
          when 'bundle_price'
            subtotal = tier.second.to_f
          end
        end
      end
    end

    [subtotal, product_variant_ids]
  end

  def get_product_variant_information(item)
    product_variant_hash = $redis.hgetall("product_variant:#{item[:product_variant_id]}")
    if product_variant_hash.any?(&:nil?) || product_variant_hash.blank? || product_variant_hash.any? { |element| element.values_at.first.to_f.negative? }
      @product_variant = ProductVariant.find_by!(id: item[:product_variant_id])
      $redis.pipelined do
        $redis.hsetnx("product_variant:#{@product_variant.id}", 'sale_quantity', @product_variant.sale_quantity)
        $redis.hsetnx("product_variant:#{@product_variant.id}", 'inventory_quantity', @product_variant.inventory_quantity)
        $redis.hmset("product_variant:#{@product_variant.id}",
                            'product_variant_id', @product_variant.id,
                            'product_id', @product_variant.product_id,
                            'price', @product_variant.price,
                            'sale_price', @product_variant.sale_price)
      end
      product_variant_hash = $redis.hgetall("product_variant:#{item[:product_variant_id]}")
    end
    product_variant_hash
  end

  def apply_shop_vouchers(order_item, subtotal, product_variant_ids)
    process_shop_voucher(order_item[:shop_voucher], subtotal, order_item[:page_id], product_variant_ids) if order_item[:shop_voucher].present?
  end

  def apply_vouchers(subtotal, emso_voucher, delivery_fee, shipping_voucher)
    delivery_fee = shipping_voucher.present? ? process_shipping_voucher(shipping_voucher, subtotal, delivery_fee) : delivery_fee
    subtotal = process_emso_voucher(emso_voucher, subtotal) if emso_voucher.present?
    [subtotal, delivery_fee]
  end

  def process_cart_items(items, current_account)
    items&.each do |item|
      shopping_carts = ShoppingCart.find_by!(account: current_account)
      cart_item = CartItem.where(product_variant_id: item[:product_variant_id], shopping_cart_id: shopping_carts.id)
      if cart_item.present?
        cart_item.destroy_all
        shopping_carts.update!(product_count: shopping_carts.cart_items.to_a.count)
      end
    end
  end

  def create_order(order_params, order_item, subtotal, order_total, delivery_fee)
    Order.create!(order_params.merge(account_id: current_account.id,
                                     note: order_item[:note],
                                     page_id: order_item[:page_id],
                                     order_items_attributes: order_item[:items],
                                     subtotal: subtotal,
                                     order_total: order_total,
                                     delivery_fee: delivery_fee,
                                     status: :pending,
                                     payment_status: :unpaid,
                                     shop_voucher: order_item[:shop_voucher]))
  end

  def order_params
    params.permit(
      order: [
        :delivery_address_id,
        :shipping_method_id,
        :emso_voucher,
        :shipping_voucher,
      ],
      order_items_attributes: [
        :page_id,
        :note,
        :delivery_fee,
        :shop_voucher,
        items: [
          :product_variant_id,
          :quantity,
        ],
      ]
    )
  end

  def set_order
    @order = Order.find_by!(id: params[:id])
  end

  def process_shop_voucher(voucher_code, subtotal, params_page_id, product_variant_ids)
    voucher_hash = get_voucher_information(voucher_code)

    used_count             = voucher_hash['used_count']
    usage_quantity         = voucher_hash['usage_quantity']
    amount                 = voucher_hash['amount'].to_f
    page_id                = voucher_hash['page_id']
    start_time             = voucher_hash['start_time']
    end_time               = voucher_hash['end_time']
    voucher_type           = voucher_hash['voucher_type']
    reward_type            = voucher_hash['reward_type']
    discount_type          = voucher_hash['discount_type']
    maximum_discount_price = voucher_hash['maximum_discount_price']
    minimum_basket_price   = voucher_hash['minimum_basket_price']
    product_ids            = JSON.parse(voucher_hash['product_ids']) if voucher_hash['product_ids'].present?

    if page_id != params_page_id || Time.zone.parse(start_time) > Time.zone.now || Time.zone.parse(end_time) < Time.zone.now
      raise Mastodon::ValidationError, "Mã giảm giá #{voucher_code} không hợp lệ"
    end

    if voucher_type == 'product_voucher' && !(product_variant_ids.nil? || product_variant_ids.all? { |id| product_ids.include?(id.to_i) })
      raise Mastodon::ValidationError, 'Mã giảm giá chỉ dùng cho một số sản phẩm nhất định'
    end

    if minimum_basket_price.present? && subtotal > minimum_basket_price.to_f
      if used_count.to_i > usage_quantity.to_i
        raise Mastodon::ValidationError, 'Mã giảm giá đã hết lượt sử dụng'
      end
      if reward_type == 'discount'
        subtotal -= amount if discount_type == 'fix_amount'
        subtotal -= [subtotal * amount / 100, maximum_discount_price.to_f].compact.min if discount_type == 'by_percentage' && maximum_discount_price.present?
        subtotal -= subtotal * amount / 100 if discount_type == 'by_percentage' && maximum_discount_price.blank?
      end
    else
      raise Mastodon::ValidationError, "Giá trị đơn hàng chưa đủ để sử dụng mã giảm giá: #{voucher_code}"
    end
    subtotal
  end

  def process_shipping_voucher(voucher_code, subtotal, delivery_fee)
    voucher_hash = get_voucher_information(voucher_code)

    used_count             = voucher_hash['used_count']
    usage_quantity         = voucher_hash['usage_quantity']
    amount                 = voucher_hash['amount'].to_f
    start_time             = voucher_hash['start_time']
    end_time               = voucher_hash['end_time']
    voucher_type           = voucher_hash['voucher_type']
    reward_type            = voucher_hash['reward_type']
    discount_type          = voucher_hash['discount_type']
    maximum_discount_price = voucher_hash['maximum_discount_price']
    minimum_basket_price   = voucher_hash['minimum_basket_price']

    if voucher_type != 'shipping_voucher' || Time.zone.parse(start_time) > Time.zone.now || Time.zone.parse(end_time) < Time.zone.now
      raise Mastodon::ValidationError, "Mã giảm giá #{voucher_code} không hợp lệ"
    end

    if minimum_basket_price.present? && subtotal > minimum_basket_price.to_f
      if used_count.to_i > usage_quantity.to_i
        raise Mastodon::ValidationError, 'Mã giảm giá đã hết lượt sử dụng'
      end
      amount = amount.to_f
      if reward_type == 'discount'
        delivery_fee -= amount if discount_type == 'fix_amount'
        delivery_fee -= [delivery_fee * amount / 100, maximum_discount_price.to_f].compact.min if discount_type == 'by_percentage' && maximum_discount_price.present?
        delivery_fee -= delivery_fee * amount / 100 if discount_type == 'by_percentage' && maximum_discount_price.blank?
      end
    else
      raise Mastodon::ValidationError, "Giá trị đơn hàng chưa đủ để sử dụng mã giảm giá: #{voucher_code}"
    end
    delivery_fee
  end

  def process_emso_voucher(voucher_code, subtotal)
    voucher_hash = get_voucher_information(voucher_code)

    used_count             = voucher_hash['used_count']
    usage_quantity         = voucher_hash['usage_quantity']
    amount                 = voucher_hash['amount'].to_f
    start_time             = voucher_hash['start_time']
    end_time               = voucher_hash['end_time']
    voucher_type           = voucher_hash['voucher_type']
    reward_type            = voucher_hash['reward_type']
    discount_type          = voucher_hash['discount_type']
    maximum_discount_price = voucher_hash['maximum_discount_price']
    minimum_basket_price   = voucher_hash['minimum_basket_price']

    if voucher_type != 'emso_voucher' || Time.zone.parse(start_time) > Time.zone.now || Time.zone.parse(end_time) < Time.zone.now
      raise Mastodon::ValidationError, "Mã giảm giá #{voucher_code} không hợp lệ"
    end

    if minimum_basket_price.present? && subtotal > minimum_basket_price.to_f
      if used_count.to_i > usage_quantity.to_i
        raise Mastodon::ValidationError, 'Mã giảm giá đã hết lượt sử dụng'
      end
      amount = amount.to_f
      if reward_type == 'discount'
        subtotal -= amount if discount_type == 'fix_amount'
        subtotal -= [subtotal * amount / 100, maximum_discount_price.to_f].compact.min if discount_type == 'by_percentage' && maximum_discount_price.present?
        subtotal -= subtotal * amount / 100 if discount_type == 'by_percentage' && maximum_discount_price.blank?
      end
    else
      raise Mastodon::ValidationError, "Giá trị đơn hàng chưa đủ để sử dụng mã giảm giá: #{voucher_code}"
    end
    subtotal
  end

  def get_voucher_information(voucher_code)
    voucher_hash = $redis.hgetall("voucher:#{voucher_code}")
    if voucher_hash.any?(&:nil?) || voucher_hash.blank?
      @voucher = Voucher.find_by!(code: voucher_code)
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
                            'product_ids', @voucher.product_ids.to_json)
      end
      voucher_hash = $redis.hgetall("voucher:#{voucher_code}")
    end

    current_used_count = voucher_hash['used_count']
    if current_used_count.blank?
      $redis.hset("voucher:#{@voucher.code}", 'used_count', @voucher.used_count)
    end

    voucher_hash
  end

  def list_order
    cached_orders
  end

  def cached_orders
    @list_order = Order.order(id: :desc)
    @list_order = @list_order.merge(Order.where(id: params[:id])) if params[:id]
    @list_order = @list_order.merge(Order.where(account_id: current_account.id)) if truthy_param?(:only_current_user)
    @list_order = @list_order.merge(Order.where(payment_status: params[:payment_status])) if params[:payment_status]
    @list_order = @list_order.merge(Order.where(status: params[:detail_status])) if params[:detail_status]

    if params[:status].present?
      if params[:status] == 'pending'
        @list_order = @list_order.merge(Order.where(status: %w(pending order_confirmed)))
      elsif params[:status] == 'pending_pick_up'
        @list_order = @list_order.merge(Order.where(status: %w(order_confirmed wait_shipping_units shipping_units_picked_up)))
      elsif params[:status] == 'transport'
        @list_order = @list_order.merge(Order.where(status: %w(wait_shipping_units shipping_units_picked_up)))
      elsif params[:status] == 'shipping'
        @list_order = @list_order.merge(Order.where(status: %w(shipping delivered)))
      elsif params[:status] == 'finish'
        @list_order = @list_order.merge(Order.where(status: 'finish'))
      elsif params[:status] == 'delivered'
        @list_order = @list_order.merge(Order.where(status: 'delivered'))
      elsif params[:status] == 'cancelled'
        @list_order = @list_order.merge(Order.where(status: 'cancelled'))
      elsif params[:status] == 'return'
        @list_order = @list_order.merge(Order.where(status: 'return'))
      end
    end
    if params[:display_name].present?
      account = Account.where(display_name: params[:display_name]).pluck(:id)
      @list_order = @list_order.merge(Order.where(account_id: account))
    end
    if params[:product_title].present?
      products = Product.search_by_title(params[:product_title]).pluck(:id)
      product_variants = ProductVariant.where(product_id: products).pluck(:id)
      if product_variants.blank?
        return []
      end
    elsif params[:product_sku].present?
      product_variants = ProductVariant.where(sku: params[:product_sku]).pluck(:id)
    end
    if product_variants.present?
      orders = OrderItem.where(product_variant_id: product_variants).pluck(:order_id)
      @list_order = @list_order.merge(Order.where(id: orders))
    end
    if params[:display_name].present?
      account = Account.where(display_name: params[:display_name]).pluck(:id)
      @list_order = @list_order.merge(Order.where(account_id: account))
    end
    if params[:start_date].present?
      start_date = Date.parse(params[:start_date])
      @list_order = @list_order.merge(Order.where('created_at >= ?', start_date.beginning_of_day))
    end
    if params[:end_date].present?
      end_date = Date.parse(params[:end_date])
      @list_order = @list_order.merge(Order.where('created_at <= ?', end_date.end_of_day))
    end
    if params[:page_id].present?
      page = Page.find_by!(id: params[:page_id])
      if page.page_accounts.where(account_id: current_account.id, role: :admin).blank?
        raise Mastodon::NotPermittedError
      end
      @list_order = @list_order.merge(Order.where(page_id: params[:page_id]))
    end
    cache_collection_paginated_by_id(
      @list_order,
      Order,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id)
    )
  end

  def load_reasons
    @list_cancel_reasons = CancelReason.order(id: :desc).where(cancel_type: params[:cancel_type])
  end
end
