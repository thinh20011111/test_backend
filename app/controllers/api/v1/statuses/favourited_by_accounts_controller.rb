# frozen_string_literal: true

class Api::V1::Statuses::FavouritedByAccountsController < Api::BaseController
  include Authorization

  before_action -> { authorize_if_got_token! :read, :'read:accounts' }
  before_action :set_status

  def index
    @favourites = load_favourites

    render json: @favourites, each_serializer: REST::FavouriteSerializer, account_relationships: AccountRelationshipsPresenter.new(@favourites.pluck(:account_id), current_account.id)
  end

  private

  def load_favourites
    scope = default_favourites
    if params[:vote_type]
      scope = scope.where(custom_vote_type: params[:vote_type])
    end
    scope = scope.where.not(account_id: current_account.excluded_from_timeline_account_ids) unless current_account.nil?
    # scope = scope.where.not(page_owner_id: current_account.page_blocks.pluck(:id)) unless current_account.nil?
    scope.merge(paginated_favourites).to_a
  end

  def default_favourites
    Favourite.where(status_id: @status.id).includes(account: [:avatar_media])
  end

  def paginated_favourites
    Favourite.paginate_by_max_id(
      limit_param(DEFAULT_ACCOUNTS_LIMIT),
      params[:max_id],
      params[:since_id],
      :account_id
    )
  end

  def set_status
    @status = Status.find(params[:status_id])
    authorize @status, :show?
  rescue Mastodon::NotPermittedError
    not_found
  end

  def pagination_params(core_params)
    params.slice(:limit).permit(:limit).merge(core_params)
  end
end
