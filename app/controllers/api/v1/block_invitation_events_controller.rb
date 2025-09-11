# frozen_string_literal: true

class Api::V1::BlockInvitationEventsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :follow, :'read:blocks' }
  before_action :require_user!
  before_action :set_block, only: [:destroy]

  def index
    @target_accounts = load_target_accounts.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :target_account_id
    )
    render json: @target_accounts, adapter: :json, each_serializer: REST::BlockSerializer, root: 'data', meta: { total: load_target_accounts.count }
  end

  def create
    @block = current_account.block_invitation_events.where(block_target_account_params).first_or_create
    render json: @block, serializer: REST::BlockSerializer
  end

  def destroy
    @block.destroy!
    render_empty_success
  end

  private

  def set_block
    @block = current_account.block_invitation_events.find(params[:id])
  end

  def load_target_accounts
    current_account.block_invitation_events.includes(:target_account).reorder(target_account_id: :desc)
  end

  def block_target_account_params
    params.permit(:target_account_id)
  end
end
