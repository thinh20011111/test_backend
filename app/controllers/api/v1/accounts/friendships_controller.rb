# frozen_string_literal: true

class Api::V1::Accounts::FriendshipsController < Api::BaseController
  # before_action -> { doorkeeper_authorize! :read, :'read:accounts' }
  before_action :set_account
  before_action :require_user!
  include Redisable
  include Cacheable

  def index
    @accounts = load_accounts
    render json: @accounts, each_serializer: REST::Lightweight::AccountSerializer,
           account_relationships: AccountRelationshipsPresenter.new(@accounts.pluck(:id), current_account.id)
  end

  private

  def relationships(**options)
    AccountRelationshipsPresenter.new(@accounts.pluck(:id), current_user.account_id, **options)
  end

  def set_account
    @account = Account.find(params[:account_id])
    raise ActiveRecord::RecordNotFound if @account.blocking?(current_account) || current_account.blocking?(@account)
  end

  def load_accounts
    return [] if hide_results?
    scope = default_accounts
    scope = scope.search_by_name(params[:keyword]) if params[:keyword]
    if params[:order_by_column]
      order = {}
      order[params[:order_by_column]] = params[:sort] == 'oldest' ? :asc : :desc
      scope = scope.reorder(order)
    else

      interaction_ids = redis.zrevrange("interactions:#{current_account.id}", 0, 40).map(&:to_i)
      scope = if interaction_ids.empty?
                scope.reorder(created_at: :desc)
              else
                scope.order_by_ids(interaction_ids, Account)
              end
    end
    if !@account.friends?(current_account) && @account.account_setting&.friend_list_visibility == 'friend'
      scope = scope.merge(Account.where(id: current_account.friendships.pluck(:account_id)))
      # return []
    elsif current_account[:id] != @account[:id] && @account.account_setting&.friend_list_visibility == 'private'
      # scope = scope.merge(Account.where(id: current_account.friendships.pluck(:account_id)))
      return []
    end
    scope = scope.merge(Friendship.where(account: @account))
    if params[:ids].present?
      scope = scope.where(id: params[:ids])
    end
    cache_collection_paginated_by_id(
      scope,
      Account,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id)
    )
  end

  def hide_results?
    @account.suspended? || (@account.hides_following? && current_account&.id != @account.id) || (current_account && @account.blocking?(current_account))
  end

  def default_accounts
    Account.without_suspended.without_locked.includes(:friendships, :account_stat).references(:friendships)
  end

  def pagination_params(core_params)
    params.slice(:limit).permit(:limit).merge(core_params)
  end
end
