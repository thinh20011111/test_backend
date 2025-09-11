# frozen_string_literal: true

class Api::V1::Comments::FavouritesController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write, :'write:favourites' }
  before_action :require_user!
  before_action :set_comment, only: [:create, :index]

  def index
    @favourites = load_favourites
    render json: @favourites, each_serializer: REST::CommentFavouriteSerializer, account_relationships: AccountRelationshipsPresenter.new(@favourites.pluck(:account_id), current_account.id)
  end

  def create
    if @comment.page_owner
      check_block = @comment.page_owner.page_blocks.where(target_account: current_account).first
      if check_block
        raise Mastodon::NotPermittedError
      end
    end
    if params[:custom_vote_type].nil?
      params[:custom_vote_type] = 'like'
    end
    CommentFavouriteService.new.call(current_account, @comment, params[:custom_vote_type], params[:page_id])

    render json: @comment, serializer: REST::CommentSerializer, page_id: params[:page_id]
  end

  def reaction_post
    if !params[:page_id].nil?
      page = Page.find_by!(id: params[:page_id])
      if page.page_accounts.where(account_id: current_account.id).blank?
        raise Mastodon::NotPermittedError
      end
      @fav = CommentFavourite.find_by(comment_id: params[:comment_id], page_id: params[:page_id])
    else
      @fav = current_account.comment_favourites.find_by(comment_id: params[:comment_id], page_id: nil)
    end
    if @fav
      render json: @fav, serializer: REST::Lightweight::CommentFavouriteSerializer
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
      fav = CommentFavourite.find_by(comment_id: params[:comment_id], page_id: params[:page_id])
    else
      fav = current_account.comment_favourites.find_by(comment_id: params[:comment_id])
    end

    if fav
      @comment = fav.comment
      if fav.page_id
        PageUnfavouriteCommentWorker.perform_async(fav.page_id, @comment.id)
        # PageUnfavouriteWorker.perform_async(fav.page_id, @comment.id)
      else
        UnfavouriteCommentWorker.perform_async(current_account.id, @comment.id)
        # UnfavouriteService.new.call(current_account, @comment)
      end
    else
      @comment = Comment.find(params[:comment_id])
      authorize @comment, :show?
    end

    render json: @comment, serializer: REST::CommentSerializer, comment_relationships: CommentRelationshipsPresenter.new([@comment.id], current_account.id, reactions_map: { @comment.id => false })
  rescue Mastodon::NotPermittedError
    not_found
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
    CommentFavourite.where(comment_id: @comment.id).includes(account: [:avatar_media])
  end

  def paginated_favourites
    CommentFavourite.paginate_by_max_id(
      limit_param(DEFAULT_ACCOUNTS_LIMIT),
      params[:max_id],
      params[:since_id],
      :account_id
    )
  end

  def set_comment
    @comment = Comment.find(params[:comment_id])
    authorize @comment, :show?
  rescue Mastodon::NotPermittedError
    not_found
  end
end
