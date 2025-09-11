# frozen_string_literal: true

class Api::V1::Accounts::FollowMomentsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:accounts' }
  before_action :require_user!
  include RoutingHelper

  def show
    @accounts = cache_collection(load_account_follows, Account, [:avatar_media])
    render json: @accounts, each_serializer: REST::Lightweight::AccountSerializer
  end

  def suggest_moments
    @accounts = load_account_moments_suggest
    render json: @accounts, each_serializer: REST::Lightweight::AccountSerializer
  end

  private

  def load_account_follows
    Account.where(suspended_at: nil)
           .where(id: Follow.where(account_id: current_account.id).select(:target_account_id))
           .where(id: Status.where(post_type: :moment).select(:account_id))
           .where.not(id: current_account.id)
           .limit(20)
  end

  def load_account_moments_suggest
    cache_collection_post account_suggestion, Account, nil, 'user'
  end

  def account_suggestion
    account_moment_suggestion.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id],
      params[:offset]
    )
  end

  def account_moment_suggestion
    AccountMomentSuggestion.new(current_account)
  end
end
