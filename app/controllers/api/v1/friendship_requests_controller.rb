# frozen_string_literal: true

class Api::V1::FriendshipRequestsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:accounts' }

  def index
    @accounts = cache_collection_paginated_by_id(
      load_accounts,
      FriendshipRequest,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset),
      [account: [:account_stat, :account_setting, :banner, avatar: [:frame]]]
    )
    render json: @accounts, adapter: :json, each_serializer: REST::FriendshipSerializer,
           relationships: AccountRelationshipsPresenter.new(@accounts.pluck(:account_id), current_user.account_id),
           root: 'data', meta: { total: load_accounts.count }
  end

  def requests
    scope = FriendshipRequest.where(account: current_account, status: :pending)
                             .select('target_account_id')
                             .includes(:target_account)
                             .where(target_account: { locked: false, suspended_at: nil })
    @accounts = cache_collection_paginated_by_id(
      scope,
      FriendshipRequest,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset),
      [:target_account]
    )

    render json: @accounts, adapter: :json, each_serializer: REST::FriendshipRequestSerializer,
           account_relationships: AccountRelationshipsPresenter.new(@accounts.pluck(:target_account_id), current_user.account_id),
           root: 'data', meta: { total: scope.count }
  end

  private

  def load_accounts
    scope = paginated_friendships
  end

  def paginated_friendships
    FriendshipRequest.joins(:account).where(target_account: current_account, status: :pending, account: { locked: false, suspended_at: nil })
  end

  def pagination_params(core_params)
    params.slice(:limit).permit(:limit).merge(core_params)
  end
end
