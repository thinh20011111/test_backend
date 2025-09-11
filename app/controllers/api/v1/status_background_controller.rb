# frozen_string_literal: true

class Api::V1::StatusBackgroundController < Api::BaseController
  # before_action :require_user!

  def index
    @lists = StatusBackground.where.not(url: nil).all
    render json: @lists, each_serializer: REST::StatusBackgroundSerializer
  end

  def background_color
    @lists = StatusBackground.where(url: nil).all
    render json: @lists, each_serializer: REST::StatusBackgroundSerializer
  end
end
