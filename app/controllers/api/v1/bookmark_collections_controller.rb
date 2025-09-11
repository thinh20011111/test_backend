# frozen_string_literal: true

class Api::V1::BookmarkCollectionsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:bookmarks' }
  before_action :require_user!
  before_action :set_bookmark_collection, only: [:show, :update, :destroy]

  def index
    @bookmark_collections = load_bookmark_collections
    render json: @bookmark_collections, each_serializer: REST::BookmarkCollectionSerializer
  end

  def create
    @bookmark_collection = BookmarkCollection.create!(account_id: current_account.id, name: params[:name])
    render json: @bookmark_collection, serializer: REST::BookmarkCollectionSerializer
  end

  def show
    render json: @bookmark_collection, serializer: REST::BookmarkCollectionSerializer
  end

  def update
    if @bookmark_collection.account_id == current_account.id
      @bookmark_collection.update!(name: params[:name])
      render json: @bookmark_collection, serializer: REST::BookmarkCollectionSerializer
    else
      raise Mastodon::NotPermittedError
    end
  end

  def destroy
    if @bookmark_collection.account_id == current_account.id
      @bookmark_collection&.destroy!
      render_empty_success
    else
      raise Mastodon::NotPermittedError
    end
  end

  private

  def set_bookmark_collection
    @bookmark_collection = BookmarkCollection.find_by!(account_id: current_account, id: params[:id])
  end

  def load_bookmark_collections
    @bookmark_collection = BookmarkCollection.where(account_id: current_account)
    @bookmark_collection.reorder(id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end
end
