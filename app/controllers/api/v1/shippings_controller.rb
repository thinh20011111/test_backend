# frozen_string_literal: true

class Api::V1::ShippingsController < Api::BaseController
  require 'net/http'
  require 'json'
  before_action :require_user!, only: [:shipping_fee, :leadtime, :available_services]

  def create
    url = URI.parse('https://dev-online-gateway.ghn.vn/shiip/public-api/v2/shipping-order/create')

    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(url.path)
    request.content_type = 'application/json'
    request['ShopId'] = ENV['GHN_SHOP_ID']
    request['Token'] = ENV['GHN_TOKEN']

    order = Order.find_by!(id: params[:order_id])
    if order.shipping_code.present?
      raise Mastodon::ValidationError, 'Đơn hàng đã lên đơn vận chuyển'
    end

    unless order.status == 'wait_shipping_units'
      raise Mastodon::ValidationError, 'Trạng thái đơn hàng không hợp lệ'
    end

    page = order.page
    if page.province.blank? || page.district.blank? || page.ward.blank?
      raise Mastodon::ValidationError, 'Trang bán hàng thiếu địa chỉ, Vui lòng cập nhật'
    end
    order.order_items
    cod_amount = 0
    if order.shipping_method_id == 'COD' && order.payment_status == 'unpaid'
      cod_amount = order.order_total.to_i
    end
    delivery_address = order.delivery_address
    items = []
    weight = 0
    length = 0
    width = 0
    height = 0

    order.order_items&.each do |item|
      weight += item.product_variant.product.weight_package * item.quantity
      length += item.product_variant.product.length_package
      width += item.product_variant.product.width_package
      height += item.product_variant.product.height_package
      items << {
        "name": item.product_variant.title,
        "code": item.product_variant.sku,
        "quantity": item.quantity,
        "price": item.price,
      }
    end

    shipping_params = {
      "payment_type_id": 2,
      "note": order.note,
      "from_name": page.title,
      "from_phone": page.phone_number,
      "from_address": page.address,
      "from_ward_name": page.ward.ward_name,
      "from_district_name": page.district.district_name,
      "from_province_name": page.province.province_name,
      "required_note": params[:required_note],
      "return_name": page.title,
      "return_phone": page.phone_number,
      "return_address": page.address,
      "return_ward_name": page.ward.ward_name,
      "return_district_name": page.district.district_name,
      "return_province_name": page.province.province_name,
      "client_order_code": order.id.to_s,
      "to_name": delivery_address.name,
      "to_phone": delivery_address.phone_number,
      "to_address": delivery_address.detail_addresses,
      "to_ward_name": delivery_address.ward.ward_name,
      "to_district_name": delivery_address.district.district_name,
      "to_province_name": delivery_address.province.province_name,
      "cod_amount": cod_amount,
      "content": 'Theo New York Times',
      "weight": weight,
      "length": length,
      "width": width,
      "height": height,
      "cod_failed_amount": 2000,
      "pick_station_id": params[:pick_station_id],
      "deliver_station_id": nil,
      "insurance_value": order.subtotal.to_i,
      "service_id": params[:service_id],
      "coupon": nil,
      "pick_shift": nil,
      "pickup_time": nil,
      "items": items,
    }

    request.body = shipping_params.to_json
    response = http.request(request)
    response_body = JSON.parse(response.body)

    if response.code == '200'
      order.update(shipping_code: response_body['data']['order_code'])
      render json: response_body
    else
      render json: { error: response_body['message'] }, status: :unprocessable_entity
    end
  end

  def shipping_fee
    url = URI.parse('https://dev-online-gateway.ghn.vn/shiip/public-api/v2/shipping-order/fee')

    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(url.path)
    request.content_type = 'application/json'
    request['ShopId'] = ENV['GHN_SHOP_ID']
    request['Token'] = ENV['GHN_TOKEN']

    if params[:order_id].present?
      order = Order.find_by!(id: params[:order_id])
      from_district = order.page.district
      delivery_address = order.delivery_address
    elsif params[:page_id].present? && params[:delivery_address_id].present?
      from_district = Page.find_by!(id: params[:page_id]).district
      delivery_address = DeliveryAddress.find_by!(account_id: current_account.id, id: params[:delivery_address_id])
    end

    weight = 0
    length = 0
    width = 0
    height = 0

    ProductVariant.where(id: params[:product_variant_ids].map { |variant| variant[:id] })
                  .includes(:product)
                  .find_each do |product_variant|
      variant = params[:product_variant_ids].find { |v| v[:id] == product_variant.id }
      product = product_variant.product
      weight += product.weight_package * variant[:quantity]
      length += product.length_package
      width += product.width_package
      height += product.height_package
    end

    shipping_params = {
      "from_district_id": from_district.district_id,
      "service_id": params[:service_id],
      "to_district_id": delivery_address.district.district_id,
      "to_ward_code": delivery_address.ward.ward_code,
      "weight": weight,
      "length": length,
      "width": width,
      "height": height,
    }

    request.body = shipping_params.to_json
    response = http.request(request)
    response_body = JSON.parse(response.body)
    response_body['data']['total'] += 10_000
    render json: response_body
  end

  def leadtime
    url = URI.parse('https://dev-online-gateway.ghn.vn/shiip/public-api/v2/shipping-order/leadtime')

    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(url.path)
    request.content_type = 'application/json'
    request['ShopId'] = ENV['GHN_SHOP_ID']
    request['Token'] = ENV['GHN_TOKEN']

    if params[:order_id].present?
      order = Order.find_by!(id: params[:order_id])
      from_district = order.page.district
      ward = order.page.ward
      delivery_address = order.delivery_address
    elsif params[:page_id].present? && params[:delivery_address_id].present?
      page = Page.find_by!(id: params[:page_id])
      from_district = page.district
      ward = page.ward
      delivery_address = DeliveryAddress.find_by!(account_id: current_account.id, id: params[:delivery_address_id])
    end

    shipping_params = {
      "from_district_id": from_district.district_id,
      "from_ward_code": ward.ward_code,
      "to_district_id": delivery_address.district.district_id,
      "to_ward_code": delivery_address.ward.ward_code,
      "service_id": params[:service_id],
    }

    request.body = shipping_params.to_json
    response = http.request(request)
    response_body = JSON.parse(response.body)
    date_time = Time.zone.at(response_body['data']['leadtime']).to_datetime

    render json: { leadtime: date_time }
  end

  def available_services
    url = URI.parse('https://dev-online-gateway.ghn.vn/shiip/public-api/v2/shipping-order/available-services')

    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(url.path)
    request.content_type = 'application/json'
    request['Token'] = ENV['GHN_TOKEN']

    if params[:order_id].present?
      order = Order.find_by!(id: params[:order_id])
      from_district = order.page.district
      delivery_address = order.delivery_address
    elsif params[:page_id].present? && params[:delivery_address_id].present?
      from_district = Page.find_by!(id: params[:page_id]).district
      delivery_address = DeliveryAddress.find_by!(account_id: current_account.id, id: params[:delivery_address_id])
    end

    shipping_params = {
      "shop_id": ENV['GHN_SHOP_ID'].to_i,
      "from_district": from_district.district_id,
      "to_district": delivery_address.district.district_id,
    }

    request.body = shipping_params.to_json
    response = http.request(request)
    response_body = JSON.parse(response.body)

    render json: response_body
  end

  def cancel_shipping
    url = URI.parse('https://dev-online-gateway.ghn.vn/shiip/public-api/v2/switch-status/cancel')

    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(url.path)
    request.content_type = 'application/json'
    request['ShopId'] = ENV['GHN_SHOP_ID']
    request['Token'] = ENV['GHN_TOKEN']

    shipping_code = Order.where(id: params[:order_ids]).pluck(:shipping_code)
    shipping_params = {
      "order_codes": shipping_code,
    }

    request.body = shipping_params.to_json
    response = http.request(request)
    response_body = JSON.parse(response.body)

    render json: response_body
  end

  def return_shipping
    url = URI.parse('https://dev-online-gateway.ghn.vn/shiip/public-api/v2/switch-status/return')

    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(url.path)
    request.content_type = 'application/json'
    request['ShopId'] = ENV['GHN_SHOP_ID']
    request['Token'] = ENV['GHN_TOKEN']

    shipping_code = Order.where(id: params[:order_ids]).pluck(:shipping_code)
    shipping_params = {
      "order_codes": shipping_code,
    }

    request.body = shipping_params.to_json
    response = http.request(request)
    response_body = JSON.parse(response.body)

    render json: response_body
  end

  def gen_token
    url = URI.parse('https://dev-online-gateway.ghn.vn/shiip/public-api/v2/a5/gen-token')

    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(url.path)
    request.content_type = 'application/json'
    request['Token'] = ENV['GHN_TOKEN']

    shipping_code = Order.where(id: params[:order_ids]).pluck(:shipping_code)
    shipping_params = {
      "order_codes": shipping_code,
    }

    request.body = shipping_params.to_json
    response = http.request(request)
    response_body = JSON.parse(response.body)

    token = response_body['data']['token']

    if params[:print_type] == 'A5'
      redirect_url = "https://dev-online-gateway.ghn.vn/a5/public-api/printA5?token=#{token}"
    elsif params[:print_type] == '80x80'
      redirect_url = "https://dev-online-gateway.ghn.vn/a5/public-api/print80x80?token=#{token}"
    elsif params[:print_type] == '50x72'
      redirect_url = "https://dev-online-gateway.ghn.vn/a5/public-api/print52x70?token=#{token}"
    end

    render json: { url: redirect_url }
  end

  def detail_shipping
    url = URI.parse('https://dev-online-gateway.ghn.vn/shiip/public-api/v2/shipping-order/detail')

    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(url.path)
    request.content_type = 'application/json'
    request['ShopId'] = ENV['GHN_SHOP_ID']
    request['Token'] = ENV['GHN_TOKEN']

    order = Order.find_by!(id: params[:order_id])
    if order.shipping_code.blank?
      raise Mastodon::ValidationError, 'Đơn hàng chưa lên đơn vận chuyển'
    end
    shipping_params = {
      "order_code": order.shipping_code,
    }

    request.body = shipping_params.to_json
    response = http.request(request)
    response_body = JSON.parse(response.body)

    render json: response_body
  end

  # API Giao lại đơn hàng
  def storing
    url = URI.parse('https://dev-online-gateway.ghn.vn/shiip/public-api/v2/switch-status/return')

    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(url.path)
    request.content_type = 'application/json'
    request['ShopId'] = ENV['GHN_SHOP_ID']
    request['Token'] = ENV['GHN_TOKEN']

    shipping_code = Order.where(id: params[:order_ids]).pluck(:shipping_code)
    shipping_params = {
      "order_codes": shipping_code,
    }

    request.body = shipping_params.to_json
    response = http.request(request)
    response_body = JSON.parse(response.body)

    render json: response_body
  end
end
