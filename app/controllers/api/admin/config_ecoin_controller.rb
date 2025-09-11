# frozen_string_literal: true

class Api::Admin::ConfigEcoinController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!, except: [:index]
  before_action :check_staff!, except: [:index]

  def index
    config_ecoin = ConfigEcoin.first
    render json: config_ecoin
  end

  def create
    config_ecoin = ConfigEcoin.create!(config_ecoin_params.merge(account_id: current_account.id))
    render json: config_ecoin
  end

  def update
    config_ecoin = ConfigEcoin.find_by!(account_id: current_account.id)
    config_ecoin.update!(config_ecoin_params)
    render json: config_ecoin
  end

  private

  def config_ecoin_params
    params.permit(:ecoin, :vnd)
  end
end
