# frozen_string_literal: true

class Api::V1::BookmarksController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:bookmarks' }
  before_action :require_user!

  def index
    @bookmarks = load_bookmarks
    status_id = @bookmarks.where(entity_type: :Status).pluck(:entity_id)
    page_id = @bookmarks.where(entity_type: :Page).pluck(:entity_id)
    @bookmarks = cache_collection_paginated_by_id(
      load_bookmarks,
      Bookmark,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset),
      [
        :bookmark_collection,
        status: Status.reblog_associated,
        page: [:page_categories, :banner],
      ]
    )
    statuses = Status.where(id: status_id).select(:id, :page_owner_id, :group_id, :account_id).all

    total_page_ids = statuses.map(&:page_owner_id) + page_id
    group_ids = statuses.map(&:group_id)
    account_ids = statuses.map(&:account_id)
    render json: @bookmarks, each_serializer: REST::BookmarkSerializer,
           page_relationships: PageRelationshipsPresenter.new(total_page_ids.compact, current_account.id),
           group_relationships: GroupRelationshipsPresenter.new(group_ids.compact, current_account.id),
           account_relationships: AccountRelationshipsPresenter.new(account_ids.compact, current_account.id),
           status_relationships: StatusRelationshipsPresenter.new(statuses.pluck(:id), current_account.id)
  end

  def create
    if params[:entity_type] == 'Status'
      @entity = Status.find_by!(id: params[:bookmark_id])
    elsif params[:entity_type] == 'Page'
      @entity = Page.find_by!(id: params[:bookmark_id])
    end
    current_account.bookmarks.find_or_create_by!(account: current_account,
                                                 entity_id: @entity.id,
                                                 entity_type: @entity.class.name,
                                                 bookmark_collection_id: params[:bookmark_collection_id])
    if params[:entity_type] == 'Status'
      render json: @entity, serializer: REST::StatusSerializer, account_relationships: AccountRelationshipsPresenter.new([@entity.account_id], current_account.id)
    elsif params[:entity_type] == 'Page'
      render json: @entity, serializer: REST::Page::PageSerializer
    end
  end

  def destroy
    bookmark = current_account.bookmarks.find_by(id: params[:id])
    bookmark&.destroy!
    render_empty_success
  end

  private

  def load_bookmarks
    @bookmarks = Bookmark.reorder(id: :desc).where(account_id: current_account.id)
    @bookmarks = @bookmarks.merge(Bookmark.where(bookmark_collection_id: params[:bookmark_collection_id])) if params[:bookmark_collection_id]
    @bookmarks = @bookmarks.merge(Bookmark.where(entity_type: params[:entity_type])) if params[:entity_type]
    @bookmarks
  end
end
