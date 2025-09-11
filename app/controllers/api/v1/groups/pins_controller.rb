# frozen_string_literal: true

class Api::V1::Groups::PinsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read, :'read:groups' }, only: [:show]
  before_action -> { doorkeeper_authorize! :write, :'write:groups' }, except: [:show]

  before_action :require_user!
  before_action :set_group

  def show
    authorize @group, :is_member?
    @statuses = @group.statuses.includes(:status_pin).where.not(status_pin: { id: nil }).reorder('status_pin.created_at desc')
    render json: @statuses, each_serializer: REST::StatusSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_account[:id]),
           pinned: true,
           group_account_relationships: GroupAccountRelationshipsPresenter.new(@statuses.pluck(:account_id), params[:group_id]),
           account_relationships: AccountRelationshipsPresenter.new(@statuses.pluck(:account_id), current_account.id)
  end

  def set_group
    @group = Group.find(params[:group_id])
  end
end
