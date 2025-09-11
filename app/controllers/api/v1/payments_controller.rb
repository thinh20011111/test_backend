# frozen_string_literal: true

class Api::V1::PaymentsController < Api::BaseController
  require 'date'
  require 'digest'
  require 'uri'
  require 'net/http'
  require 'openssl'

  before_action :checksum_valid!, only: [:vnpay_return, :vnpay_ipn]
  before_action :update_account_balance, only: [:vnpay_return, :vtcpay_return]
  before_action :config_ecoin, only: [:vnpay_return, :vtcpay_return]

  def create_payment_url
    ip_addr = request.remote_ip
    vnp_url = ENV['VNP_URL']
    tmn_code = ENV['VNP_TMN_CODE']
    secret_key = ENV['VNP_HASH_SECRET']
    return_url = ENV['VNP_RETURN_URL']
    bank_code = params[:bank_code]
    locale = params[:language] || 'vn'
    curr_code = 'VND'
    date = DateTime.now
    create_date = date.strftime('%Y%m%d%H%M%S')
    tmp = Mastodon::Snowflake.id_at(DateTime.now.utc.day.to_i)

    order_id = if params[:order_id].present?
                 "Order_#{params[:order_id]}_#{tmp}"
               elsif params[:course_id].present?
                 "Course_#{params[:course_id]}_#{tmp}"
               else
                 tmp
               end

    if params[:order_id].present?
      order = Order.find_by!(id: params[:order_id])
      if order.payment_status == 'paid'
        raise Mastodon::ValidationError, 'Đơn hàng đã được thanh toán'
      elsif order.shipping_method_id == 'VNPAY'
        amount = order.order_total.to_i * 100
      else
        raise Mastodon::ValidationError, 'Vui lòng đổi phương thức thanh toán phù hợp'
      end
    elsif params[:course_id].present?
      course = Course.find_by!(id: params[:course_id])
      if course.price.present?
        amount = course.price.to_i * 100
      end
    else
      amount = params[:amount].to_i * 100
    end
    order_info = if params[:order_id].present?
                   "Thanh toán đơn hàng #{params[:order_id]}"
                 elsif params[:course_id].present?
                  "Thanh toán đơn hàng #{params[:course_id]}"
                 else
                  params[:order_description]
                 end
    order_type = params[:order_type]

    vnp_params = {
      'vnp_Version' => '2.1.0',
      'vnp_Command' => 'pay',
      'vnp_TmnCode' => tmn_code,
      'vnp_Locale' => locale,
      'vnp_CurrCode' => curr_code,
      'vnp_TxnRef' => order_id,
      'vnp_OrderInfo' => order_info,
      'vnp_OrderType' => order_type,
      'vnp_Amount' => amount,
      'vnp_ReturnUrl' => return_url,
      'vnp_IpAddr' => ip_addr,
      'vnp_CreateDate' => create_date,
    }

    if bank_code.present?
      vnp_params['vnp_BankCode'] = bank_code
    end

    field_names = vnp_params.keys.to_a
    field_names.sort!
    hash_data = ''
    query = ''
    field_names.each_with_index do |field_name, index|
      field_value = vnp_params[field_name].to_s
      next unless field_value != '' && !field_value.nil?
      # Build hash data
      hash_data += "#{field_name}=#{URI.encode_www_form_component(field_value)}"
      # Build query
      query += "#{URI.encode_www_form_component(field_name)}=#{URI.encode_www_form_component(field_value)}"
      query += '&' if index < field_names.size - 1
      hash_data += '&' if index < field_names.size - 1
    end

    Transaction.where(account: current_account,
                      order_id: order_id,
                      amount: amount / 100,
                      note: order_info,
                      status: :pending,
                      transaction_type: 'income').first_or_create!

    query_url = query
    digest = OpenSSL::Digest.new('sha512')
    signature = OpenSSL::HMAC.hexdigest(digest, secret_key, hash_data)
    query_url += "&vnp_SecureHash=#{signature}"
    payment_url = vnp_url + '?' + query_url
    render json: { payment_url: payment_url, status: 302 } and return
  end

  def vnpay_return
    if params['vnp_ResponseCode'] == '00'
      entity_type = params['vnp_TxnRef'].split('_').first
      entity_id = params['vnp_TxnRef'].split('_').second

      redirect_url = if entity_type.present? && entity_type == 'Order'
                       ENV['END_POINT_WEB'] + '/vnpay_return?status=success&order_id=' + entity_id
                     elsif entity_type.present? && entity_type == 'Course'
                       ENV['END_POINT_WEB'] + '/vnpay_return?status=success&course_id=' + entity_id
                     else
                       ENV['END_POINT_WEB'] + '/vnpay_return?status=success'
                     end
    else
      redirect_url = ENV['END_POINT_WEB'] + '/vnpay_return?status=error&code=' + params['vnp_ResponseCode']
    end
    redirect_to redirect_url
  end

  def vnpay_ipn
    order_id = params['vnp_TxnRef']
    rsp_code = params['vnp_ResponseCode']
    transaction = Transaction.find_by(order_id: order_id)

    if transaction.present?
      if transaction.status == 'pending'
        amount = params['vnp_Amount'].to_i / 100
        if transaction.amount == amount && rsp_code == '00'
          transaction.update!(status: :success, transaction_number: params['vnp_TransactionNo'])
          render json: { RspCode: '00', Message: 'Confirm Success' }
        else
          render json: { RspCode: '04', Message: 'Invalid amount' }
        end
      else
        render json: { RspCode: '02', Message: 'Order already confirmed' }
      end
    else
      render json: { RspCode: '01', Message: 'Order not found' }
    end
  rescue => e
    logger.error("VNPAY with params #{params}: #{e.message}")
    render json: { RspCode: '99', Message: 'Unknow error' }
  end

  def create_vtcpay_url
    if params[:order_id].present?
      order = Order.find_by!(id: params[:order_id])
      if order.payment_status == 'paid'
        raise Mastodon::ValidationError, 'Đơn hàng đã được thanh toán'
      elsif order.shipping_method_id == 'VTCPAY'
        amount = order.order_total.to_i
      else
        raise Mastodon::ValidationError, 'Vui lòng đổi phương thức thanh toán phù hợp'
      end
    elsif params[:course_id].present?
      course = Course.find_by!(id: params[:course_id])
      if course.price.present?
        amount = course.price.to_i
      end
    else
      amount = params[:amount].to_i
    end
    vtcpay_url = ENV['VTCPAY_URL']
    tmp = Mastodon::Snowflake.id_at(DateTime.now.utc.day.to_i)
    reference_number = if params[:order_id].present?
                         "Order_#{params[:order_id]}_#{tmp}"
                       elsif params[:course_id].present?
                         "Course_#{params[:course_id]}_#{tmp}"
                       else
                         tmp
                       end
    url_return = ENV['VTCPAY_URL_RETURN']
    website_id = ENV['VTCPAY_WEBID']
    security_code = ENV['VTCPAY_SECURITY_CODE']

    order_description = params[:order_description].presence || "Thanh toán đơn hàng #{reference_number}"

    vtcpay_params = {
      'amount' => amount,
      'currency' => 'VND',
      'receiver_account' => '0963465816',
      'reference_number' => reference_number,
      'url_return' => url_return,
      'website_id' => website_id,
    }

    field_names = vtcpay_params.keys.to_a
    field_names.sort!
    hash_data = ''
    query = ''
    signature_data = ''
    field_names.each_with_index do |field_name, index|
      field_value = vtcpay_params[field_name].to_s
      next unless field_value != '' && !field_value.nil?
      # Build hash data
      hash_data += "#{field_name}=#{URI.encode_www_form_component(field_value)}"
      signature_data += field_value.to_s
      # Build query
      query += "#{URI.encode_www_form_component(field_name)}=#{URI.encode_www_form_component(field_value)}"
      query += '&' if index < field_names.size - 1
      hash_data += '&' if index < field_names.size - 1
      signature_data += '|' if index < field_names.size - 1
    end

    Transaction.where(account: current_account,
                      order_id: reference_number,
                      amount: amount,
                      note: order_description,
                      status: :pending,
                      transaction_type: 'income').first_or_create!

    query_url = query
    signature_data += "|#{security_code}"
    signature = Digest::SHA256.hexdigest signature_data
    query_url += "&signature=#{signature}"
    payment_url = vtcpay_url + '?' + query_url
    render json: { payment_url: payment_url, status: 302, signature_data: signature_data } and return
  end

  def vtcpay_return
    if params['status'] == '1'
      entity_type = params['reference_number'].split('_').first
      entity_id = params['reference_number'].split('_').second

      redirect_url = if entity_type.present? && entity_type == 'Order'
                       ENV['END_POINT_WEB'] + '/vtcpay_return?status=success&order_id=' + entity_id
                     elsif entity_type.present? && entity_type == 'Course'
                       ENV['END_POINT_WEB'] + '/vtcpay_return?status=success&course_id=' + entity_id
                     else
                       ENV['END_POINT_WEB'] + '/vtcpay_return?status=success'
                     end
    else
      redirect_url = ENV['END_POINT_WEB'] + '/vtcpay_return?status=error&code=' + params['status']
    end
    redirect_to redirect_url
  end

  def vtcpay_return_post
    logger = Logger.new('log/payment.log')
    data = params[:data]
    security_code = ENV['VTCPAY_SECURITY_CODE']
    signature_data = params[:data] + "|#{security_code}"
    signature = Digest::SHA256.hexdigest signature_data

    arr_param_return = data.split('|')
    status = arr_param_return[4]
    message = get_status_message(status)
    if signature == params[:signature].downcase
      logger.info("Chữ ký hợp lệ: #{params}")
      render json: { message: message, signature: 'Chữ ký hợp lệ', data: params }
    else
      logger.info("Chữ ký sai: #{params}")
      render json: { message: message, signature: 'Chữ ký sai', data: params }
    end
  end

  private

  def checksum_valid!
    secure_hash = params['vnp_SecureHash']
    vnp_params = params.except(:vnp_SecureHash, :controller, :action)

    field_names = vnp_params.keys.to_a
    field_names.sort!
    hash_data = ''
    field_names.each_with_index do |field_name, index|
      field_value = vnp_params[field_name].to_s
      if field_value != '' && !field_value.nil?
        hash_data += "#{field_name}=#{URI.encode_www_form_component(field_value)}"
        hash_data += '&' if index < field_names.size - 1
      end
    end

    secret_key = ENV['VNP_HASH_SECRET']
    digest = OpenSSL::Digest.new('sha512')
    signature = OpenSSL::HMAC.hexdigest(digest, secret_key, hash_data)
    if secure_hash == signature
      true
    else
      render json: { RspCode: '97', Message: 'Fail checksum' }
    end
  end

  def update_account_balance
    order_id = params[:vnp_TxnRef] || params[:reference_number]
    transaction = Transaction.find_by!(order_id: order_id)
    if params['vnp_ResponseCode'] == '00' || params['status'] == '1'
      if order_id.present?
        entity_type = order_id.split('_').first
        entity_id = order_id.split('_').second
      end
      if entity_type.present? && entity_type == 'Order'
        order = Order.find_by(id: entity_id)
        update_order(order)
        source_transaction = :payment_course
        transaction.update!(status: :success,
                            entity_id: order.id,
                            entity_type: order.class.name)
      elsif entity_type.present? && entity_type == 'Course'
        source_transaction = :payment_order
        course = Course.find_by(id: entity_id)
        token = "course-#{current_account.id}-#{course.id}-#{Mastodon::Snowflake.id_at(DateTime.now.utc.to_i)}"
        transaction.update!(status: :success,
                            entity_id: course.id,
                            entity_type: course.class.name,
                            token: token)
      else
        account_balance = AccountBalance.where(account_id: transaction.account_id).first_or_create!
        account_balance.with_lock do
          if params['vnp_Amount'].present?
            account_balance.balance += params['vnp_Amount'].to_i * config_ecoin.ecoin / config_ecoin.vnd / 100
          elsif params['amount'].present?
            account_balance.balance += params['amount'].to_i * config_ecoin.ecoin / config_ecoin.vnd
          end
          account_balance.save!
        end
        source_transaction = :deposit
      end
      ecoin_amount = if params['vnp_Amount'].present?
                       params['vnp_Amount'].to_i * config_ecoin.ecoin / config_ecoin.vnd / 100
                     elsif params['amount'].present?
                       params['amount'].to_i * config_ecoin.ecoin / config_ecoin.vnd
                     else
                       0
                     end
      # detail_type = if params['vnp_Amount'].present?
      #                 'vnpay'
      #               elsif params['amount'].present?
      #                 'vtcpay'
      #               else
      #                 nil
      #               end
      transaction.update(status: :success, source_transaction: source_transaction, ecoin_amount: ecoin_amount)
    else
      transaction.update(status: :error)
    end
  end

  def config_ecoin
    ConfigEcoin.select(:id, :ecoin, :vnd).first
  end

  def update_order(order)
    order.with_lock do
      order.update!(payment_status: :paid, payment_time: Time.now.utc)
      order.child_orders.update_all(payment_status: :paid, payment_time: Time.now.utc)
    end
    order.order_items&.each do |order_item|
      @product_variant = ProductVariant.find_by!(id: order_item[:product_variant_id])
      @product = Product.find_by!(id: @product_variant.product_id)
      @product&.increment!(:sold, order_item[:quantity])
    end
  end

  def get_status_message(status)
    status = status.to_i
    message = ''
    message = case status
              when 1
                'Giao dịch thành công'
              when 0
                'Giao dịch ở trạng thái khởi tạo'
              when -1
                'Giao dịch thất bại'
              when -9
                'Khách hàng tự hủy giao dịch'
              when -3
                'Quản trị VTC hủy giao dịch'
              when -4
                'Thẻ/tài khoản không đủ điều kiện giao dịch (Đang bị khóa, chưa đăng ký thanh toán online …)'
              when -5
                'Số dư thẻ/tài khoản khách hàng không đủ để thực hiện giao dịch'
              when -6
                'Lỗi giao dịch tại VTC'
              when -7
                'Khách hàng nhập sai thông tin thanh toán ( Sai thông tin tài khoản hoặc sai OTP)'
              when -8
                'Quá hạn mức giao dịch trong ngày'
              when -22
                'Số tiền thanh toán đơn hàng quá nhỏ'
              when -24
                'Đơn vị tiền tệ thanh toán đơn hàng không hợp lệ'
              when -25
                'Tài khoản VTC Pay nhận tiền của Merchant không tồn tại.'
              when -28
                'Thiếu tham số bắt buộc phải có trong một đơn hàng thanh toán online'
              when -29
                'Tham số request không hợp lệ'
              when -21
                'Trùng mã giao dịch, Có thể do xử lý duplicate không tốt nên bị trùng, mạng chậm hoặc khách hàng nhấn F5, hoặc cơ chế sinh mã GD của đối tác không tốt, đối tác cần kiểm tra lại để biết thời gian, số tiền và trạng thái của giao dịch này tại VTC'
              when -23
                'WebsiteID không tồn tại'
              when -99
                'Lỗi chưa rõ nguyên nhân và chưa biết trạng thái giao dịch. Cần kiểm tra để biết giao dịch thành công hay thất bại'
              else
                'Lỗi chưa rõ nguyên nhân và chưa biết trạng thái giao dịch. Cần kiểm tra để biết giao dịch thành công hay thất bại'
              end
    message
  end
end
