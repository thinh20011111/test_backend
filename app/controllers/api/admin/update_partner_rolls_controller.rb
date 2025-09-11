# frozen_string_literal: true

class Api::Admin::UpdatePartnerRollsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_user, only: [:update]

  def update
    if @user.admin || @user.moderator
      raise Mastodon::ValidationError, 'Tài khoản là admin/moderator của emso'
    end
    @user.update!(update_params)
    render json: @user
  end

  private

  def set_user
    @user = User.find_by(id: params[:id]) || User.find_by(account_id: params[:id])
  end

  def update_params
    params.permit(:partner_roll)
  end
end
