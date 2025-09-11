# frozen_string_literal: true

class Api::V1::Statuses::FavouritesController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write, :'write:favourites' }
  before_action :require_user!
  before_action :set_status, only: [:create]

  def index
    @favourites = load_favourites

    render json: @favourites, each_serializer: REST::FavouriteSerializer, account_relationships: AccountRelationshipsPresenter.new(@favourites.pluck(:account_id), current_account.id)
  end

  def create
    if @status.page
      check_block = @status.page.page_blocks.where(target_account: current_account).first
      if check_block
        raise Mastodon::NotPermittedError
      end
    end
    if params[:custom_vote_type].nil?
      params[:custom_vote_type] = 'like'
    end
    FavouriteService.new.call(current_account, @status, params[:custom_vote_type], params[:page_id])

    if @status.post_type == 'media'
      render json: @status, serializer: REST::SubStatusSerializer
    else
      render json: @status, serializer: REST::StatusSerializer, page_id: params[:page_id]
    end
  end

  def reaction_post
    if !params[:page_id].nil?
      page = Page.find_by!(id: params[:page_id])
      if page.page_accounts.where(account_id: current_account.id, role: [:admin, :owner]).blank?
        raise Mastodon::NotPermittedError
      end
      @fav = Favourite.find_by(status_id: params[:status_id], page_id: params[:page_id])
    else
      @fav = current_account.favourites.find_by(status_id: params[:status_id], page_id: nil)
    end
    if @fav
      render json: @fav, serializer: REST::Lightweight::FavouriteSerializer
    else
      render json: {}
    end
  end

  def destroy
    if params[:page_id]
      page = Page.find_by!(id: params[:page_id])
      if page.page_accounts.where(account_id: current_account.id).blank?
        raise Mastodon::NotPermittedError
      end
      fav = Favourite.find_by(status_id: params[:status_id], page_id: params[:page_id])
    else
      fav = current_account.favourites.find_by(status_id: params[:status_id])
    end

    if fav
      @status = fav.status
      if fav.page_id
        PageUnfavouriteWorker.perform_async(fav.page_id, @status.id)
        # PageUnfavouriteWorker.new.perform(fav.page_id, @status.id)
      else
        UnfavouriteWorker.perform_async(current_account.id, @status.id)
        # UnfavouriteService.new.call(current_account, @status)
      end
    else
      @status = Status.find(params[:status_id])
      authorize @status, :show?
    end

    render json: @status, serializer: REST::StatusSerializer, status_relationships: StatusRelationshipsPresenter.new([@status.id], current_account.id, reactions_map: { @status.id => false })
  rescue Mastodon::NotPermittedError
    not_found
  end

  private

  def set_status
    @status = Status.find(params[:status_id])
    authorize @status, :show?
  rescue Mastodon::NotPermittedError
    not_found
  end
end
