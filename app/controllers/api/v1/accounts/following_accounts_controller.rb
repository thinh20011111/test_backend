# frozen_string_literal: true

class Api::V1::Accounts::FollowingAccountsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:accounts' }
  before_action :set_account
  # after_action :insert_pagination_headers

  def index
    @accounts = load_accounts
    render json: @accounts, each_serializer: REST::Lightweight::AccountSerializer,
           account_relationships: AccountRelationshipsPresenter.new(@accounts.pluck(:id), current_account.id)
  end

  private

  def set_account
    @account = Account.find(params[:account_id])
    raise ActiveRecord::RecordNotFound if @account.blocking?(current_account) || current_account.blocking?(@account)
  end

  def load_accounts
    return [] if hide_results?

    scope = default_accounts
    scope = scope.where.not(id: current_account.excluded_from_timeline_account_ids) unless current_account.nil? || current_account.id == @account.id

    if !@account.friends?(current_account) && current_account[:id] != @account[:id] && @account.account_setting&.following_visibility == 'friend'
      # scope = scope.merge(Account.where(id: current_account.friendships.pluck(:account_id)))
      return []
    elsif current_account[:id] != @account[:id] && @account.account_setting&.following_visibility == 'private'
      # scope = scope.merge(Account.where(id: current_account.friendships.pluck(:account_id)))
      return []
    end

    scope = scope.merge(Follow.where(account: @account))

    cache_collection_paginated_by_id(
      scope,
      Account,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id),
      [:user, :account_stat, :status_earn_money, banner: [status_media: [:status_stat]], avatar_media: [status_media: [:status_stat]], status_identity_verification: [:identity_card_front, :identity_card_back, :identity_verification_video]]
    )
    # scope.merge(paginated_follows).to_a
  end

  def hide_results?
    @account.suspended? || (@account.hides_following? && current_account&.id != @account.id) || (current_account && @account.blocking?(current_account))
  end

  def default_accounts
    Account.includes(:passive_relationships, :account_stat).references(:passive_relationships)
  end

  def paginated_follows
    Follow.where(account: @account).paginate_by_max_id(
      limit_param(DEFAULT_ACCOUNTS_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end

  def insert_pagination_headers
    set_pagination_headers(next_path, prev_path)
  end

  def next_path
    if records_continue?
      api_v1_account_following_index_url pagination_params(max_id: pagination_max_id)
    end
  end

  def prev_path
    unless @accounts.empty?
      api_v1_account_following_index_url pagination_params(since_id: pagination_since_id)
    end
  end

  def pagination_max_id
    @accounts.last.passive_relationships.first.id
  end

  def pagination_since_id
    @accounts.first.passive_relationships.first.id
  end

  def records_continue?
    @accounts.size == limit_param(DEFAULT_ACCOUNTS_LIMIT)
  end

  def pagination_params(core_params)
    params.slice(:limit).permit(:limit).merge(core_params)
  end
end
