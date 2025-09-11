# frozen_string_literal: true

class Api::V1::BlockMessagesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :follow, :'read:blocks' }
  before_action :require_user!
  before_action :set_block, only: [:destroy]
  include AccountSync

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
    @block = current_account.block_messages.where(block_target_account_params).first_or_create
    payload = {
      "message": {
        "msg": 'method',
        "id": '65',
        "method": 'blockUser',
        "params": [
          {
            "rid": [@block.account_id, @block.target_account_id].sort.join('').to_s,
            "blocked": @block.target_account_id.to_s,
          },
        ],
      }.to_json,
    }

    sync_api_chat(payload, current_account, 'block_account')

    render json: @block, serializer: REST::BlockSerializer
  end

  def destroy
    if Block.where(account_id: current_account.id, target_account_id: @block.target_account_id).exists?
      raise Mastodon::ValidationError, 'Bạn cần bỏ chặn trên emso trước'
    end
    @block.destroy!
    payload = {
      "message": {
        "msg": 'method',
        "id": '65',
        "method": 'unblockUser',
        "params": [
          {
            "rid": [@block.account_id, @block.target_account_id].sort.join('').to_s,
            "blocked": @block.target_account_id.to_s,
          },
        ],
      }.to_json,
    }

    sync_api_chat(payload, current_account, 'unblock_account')

    render_empty_success
  end

  private

  def set_block
    @block = current_account.block_messages.find_by!(target_account_id: params[:id])
  end

  def load_target_accounts
    current_account.block_messages.includes(:target_account).where.not(id: current_account.block_relationships.pluck(:target_account_id)).reorder(target_account_id: :desc)
  end

  def block_target_account_params
    params.permit(:target_account_id)
  end
end
