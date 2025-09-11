# frozen_string_literal: true

class Api::V1::WebhooksController < Api::BaseController
  skip_before_action :verify_authenticity_token # Skip CSRF protection for the webhook

  def receive
    logger = Logger.new('log/webhook.log')
    data = JSON.parse(request.body.read)

    logger.info("data: #{data}")

    shipping_code = data['OrderCode']
    shipping_status = data['status']
    order = Order.find_by!(shipping_code: shipping_code)
    order.update!(shipping_status: shipping_status)
    # head :ok
    render json: { code: 200, status: 'success' }, status: :ok
  end
end
