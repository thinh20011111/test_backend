# frozen_string_literal: true

class Api::V1::Groups::SettingsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write, :'write:groups' }
  before_action :require_user!
  before_action :set_group

  def update
    authorize @group, :update?
    @group.update!(group_params)
    render json: @group, serializer: REST::GroupSerializer
  end

  private

  def set_group
    @group = Group.find(params[:group_id])
  end

  def group_params
    params.permit('requires_post_approval', 'post_permission_setting')
  end
end
