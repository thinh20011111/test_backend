class Api::V1::DeviceTokensController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!

  def create
    # DeviceToken.where(device_id: device_token_params[:device_id]).where.not(account_id: current_account.id).delete_all
    @check_device = DeviceToken.where(device_id: device_token_params[:device_id], account_id: current_account.id).first
    if @check_device.nil?
      @device_token = DeviceToken.where(device_token: device_token_params[:device_token], account_id: current_account.id).first_or_create!(device_token_params.merge(account_id: current_account.id))
    else
      @check_device.update(device_token_params)
    end

    render_empty_success
  end

  def destroy
    @device_token = DeviceToken.where(device_token: params[:id], account_id: current_account.id).destroy_all
    render_empty_success
  end

  private

  def device_token_params
    params.permit(:device_token, :platform, :device_id)
  end
end
