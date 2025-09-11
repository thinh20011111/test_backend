class Api::V1::ConfigsController < Api::BaseController
  def index
    register_value = $redis.get('config:register')
    buy_value = $redis.get('config:buy')
    buy_coin = $redis.get('config:buy_coin')
    render json: { register: register_value, buy: buy_value, buy_coin: buy_coin }
  end
end
