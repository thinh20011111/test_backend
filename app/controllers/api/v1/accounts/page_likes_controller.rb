# frozen_string_literal: true

class Api::V1::Accounts::PageLikesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:accounts' }
  before_action :set_account

  def show
    @page_likes = load_page_likes.page(params[:page]).per(limit_param(20))
    @page_likes = cache_collection(@page_likes, PageLike, [page: [:avatar_status, :banner_status, :page_categories, :avatar_media, :banner]])
    render json: @page_likes, adapter: :json, each_serializer: REST::Page::PageLikeSerializer,
           page_relationships: relationships,
           root: 'data', meta: { total: load_page_likes.count }
  end

  def page_likes_watch
    @page_likes_watch = load_page_likes_watch.page(params[:page]).per(limit_param(20))
    @page_likes_watch = cache_collection(@page_likes_watch, Page, [:avatar_status, :avatar_media, :banner, :banner_status, :page_categories])
    render json: @page_likes_watch, adapter: :json, each_serializer: REST::Lightweight::PageSerializer,
           page_relationships: relationship,
           root: 'data', meta: { total: load_page_likes_watch.size }
  end

  private

  def set_account
    @account = Account.find(params[:account_id])
    raise ActiveRecord::RecordNotFound if @account.blocking?(current_account) || current_account.blocking?(@account)
  end

  def load_page_likes
    scope = PageLike.where(account_id: current_account.id, page_id: Page.where(id: current_account.page_likes.select(:page_id), is_published: true)
                                                                        .where.not(id: PageBlock.where(target_account_id: current_account.id).select(:page_id))
                                                                        .where.not(id: PageAccount.where(account: current_account).select(:page_id))
                                                                        .select(:id))
    scope = scope.reorder(created_at: params[:sort_direction]) if params[:sort_direction]
    scope
  end

  def load_page_likes_watch
    page_likes_watch = Page.where(id: current_account.page_likes.select(:page_id))
                           .where(is_published: true, status: [:active, :pending])
                           .where('watches_count > 0')
    page_likes_watch = page_likes_watch.reorder(created_at: params[:sort_direction]) if params[:sort_direction]
    page_likes_watch
  end

  def relationships(**options)
    PageRelationshipsPresenter.new(@page_likes.pluck(:page_id), current_account.id, **options)
  end

  def relationship(**options)
    PageRelationshipsPresenter.new(@page_likes_watch.pluck(:id), current_account.id, **options)
  end
end
