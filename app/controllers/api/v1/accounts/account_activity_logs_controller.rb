# frozen_string_literal: true

class Api::V1::Accounts::AccountActivityLogsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:statuses' }
  before_action :require_user!

  def reactions_logs
    load_favourites = Favourite.where(account_id: current_account.id).order(id: :desc)
    if params[:start_date].present? && params[:due_date].present?
      start_of_start_date = Time.zone.parse(params[:start_date]).beginning_of_day
      end_of_due_date = Time.zone.parse(params[:due_date]).end_of_day
      load_favourites = load_favourites.merge(Favourite.where(created_at: start_of_start_date..end_of_due_date))
    end
    count = load_favourites.count
    @favourites = cache_collection_paginated_by_id(load_favourites,
                                                   Favourite,
                                                   limit_param(DEFAULT_STATUSES_LIMIT),
                                                   params_slice(:max_id, :since_id, :min_id, :offset))

    render json: @favourites, adapter: :json, each_serializer: REST::History::FavouriteSerializer,
           root: 'data', meta: { total: count }
  end

  def status_logs
    associations = [
      page: [:avatar_media, :banner, :page_categories],
      group: [:banner],
      target_account: [avatar_media: [:frame]],
      account: [avatar_media: [:frame]],
      media_attachments: [:frame],
    ]
    case params[:status_type]
    when 'comments'
      load_statuses = Status.where(account_id: current_account.id).where.not(in_reply_to_id: nil).order(id: :desc)
      # abort load_statuses.inspect
      associations << { thread: [:account, page_owner: [:avatar_media, :banner, :page_categories]] }
      associations << { page_owner: [:avatar_media, :banner, :page_categories] }
    when 'all_status_logs'
      load_statuses = Status.where(account_id: current_account.id, target_account_id: current_account.id).where(in_reply_to_id: nil, page_owner_id: nil).order(id: :desc)
      associations << { reblog: [:media_attachments, :status_stat, :life_event, account: [:avatar_media]] }
      associations << :life_event
      associations << { event: [:banner] }
      associations << { project: [:banner] }
    when 'other_timelines_statuses'
      load_statuses = Status.where(account_id: current_account.id).where.not(target_account_id: nil).order(id: :desc)
    when 'your_timelines_statuses'
      load_statuses = Status.where(target_account_id: current_account.id).order(id: :desc)
    when 'livestream'
      load_statuses = Status.where(post_type: 'livestream').includes(:watch_histories).where(watch_histories: { account_id: current_account.id }).reorder('watch_histories.id DESC')
    when 'status_mentions'
      load_statuses = Status.includes(:media_attachments).where(media_attachments: { id: nil })
                            .where(id: pluck_tag_and_mention_status_id)
                            .order(id: :desc)
    when 'media_mentions'
      load_statuses = Status.includes(:media_attachments).where.not(media_attachments: { id: nil })
                            .where(id: pluck_tag_and_mention_status_id)
                            .order(id: :desc)
    end

    if params[:start_date].present? && params[:due_date].present?
      start_of_start_date = Time.zone.parse(params[:start_date]).beginning_of_day
      end_of_due_date = Time.zone.parse(params[:due_date]).end_of_day
      load_statuses = load_statuses.where(created_at: start_of_start_date..end_of_due_date)
    end

    count = load_statuses.count

    limit = params[:limit].present? ? params[:limit].to_i : DEFAULT_STATUSES_LIMIT
    if params[:offset].present?
      offset = params[:offset].present? ? params[:offset].to_i : 0
      query = load_statuses.offset(offset).limit(limit)
    elsif params[:max_id].present?
      query = load_statuses.where('statuses.id < ?', params[:max_id]).limit(limit)
    else
      query = load_statuses.limit(limit)
    end

    @statuses = cache_collection(query, Status, associations)
    account_ids = []
    page_ids = []
    @statuses.each do |status|
      account_ids << status.thread&.account_id
      page_ids << status.thread&.page_owner_id
    end
    render json: @statuses, adapter: :json, each_serializer: REST::StatusLogSerializer,
           status_type: params[:status_type],
           account_relationships: AccountRelationshipsPresenter.new(account_ids.compact, current_account.id),
           page_relationships: PageRelationshipsPresenter.new(page_ids.compact, current_account.id),
           root: 'data', meta: { total: count }
  end

  def bookmark_collections_logs
    bookmark_collections = BookmarkCollection.where(account_id: current_account)
    if params[:start_date].present? && params[:due_date].present?
      start_of_start_date = Time.zone.parse(params[:start_date]).beginning_of_day
      end_of_due_date = Time.zone.parse(params[:due_date]).end_of_day
      bookmark_collections = bookmark_collections.merge(BookmarkCollection.where(created_at: start_of_start_date..end_of_due_date))
    end
    count = bookmark_collections.count
    @bookmark_collections = cache_collection_paginated_by_id(bookmark_collections,
                                                             BookmarkCollection,
                                                             limit_param(DEFAULT_STATUSES_LIMIT),
                                                             params_slice(:max_id, :since_id, :min_id, :offset))

    render json: @bookmark_collections, adapter: :json, each_serializer: REST::BookmarkCollectionSerializer,
           root: 'data', meta: { total: count }
  end

  def status_bookmarks_logs
    status_bookmarks = Bookmark.where(account_id: current_account.id, entity_type: 'Status').order(id: :desc)

    count = status_bookmarks.count
    @status_bookmarks = cache_collection_paginated_by_id(status_bookmarks,
                                                         Bookmark,
                                                         limit_param(DEFAULT_STATUSES_LIMIT),
                                                         params_slice(:max_id, :since_id, :min_id, :offset))

    render json: @status_bookmarks, each_serializer: REST::BookmarkSerializer,
           root: 'data', meta: { total: count }
  end

  def pages_logs
    page_likes = PageLike.joins(page: [:avatar_status, :banner_status, :page_categories])
                         .from("(#{current_account.page_likes.joins(:page).where(page: { is_published: true }).select(:id, :account_id, :page_id, :created_at, :updated_at).to_sql}
                         UNION #{current_account.page_follows.joins(:page).where(page: { is_published: true }).select(:id, :account_id, :page_id, :created_at, :updated_at).where.not(page_id: current_account.page_likes.select(:page_id)).to_sql}) AS page_likes")
                         .where.not(page_id: PageBlock.where(target_account_id: current_account.id).pluck(:page_id))

    if params[:start_date].present? && params[:due_date].present?
      start_of_start_date = Time.zone.parse(params[:start_date]).beginning_of_day
      end_of_due_date = Time.zone.parse(params[:due_date]).end_of_day
      page_likes = page_likes.merge(PageLike.where(created_at: start_of_start_date..end_of_due_date))
    end

    count = page_likes.count
    @page_likes = cache_collection_paginated_by_id(page_likes,
                                                   PageLike,
                                                   limit_param(DEFAULT_STATUSES_LIMIT),
                                                   params_slice(:max_id, :since_id, :min_id, :offset))

    render json: @page_likes, adapter: :json, each_serializer: REST::Page::PageLikeSerializer,
           page_relationships: PageRelationshipsPresenter.new(@page_likes.pluck(:page_id), current_account.id),
           root: 'data', meta: { total: count }
  end

  private

  def pluck_tag_and_mention_status_id
    limit = params[:limit].present? ? params[:limit].to_i : DEFAULT_STATUSES_LIMIT
    offset = params[:offset].present? ? params[:offset].to_i : 0
    tag_query = StatusTag.where(entity_id: current_account.id, status: [:pending, :approved]).order(status_id: :desc)
    mention_query = Mention.where(account_id: current_account.id).order(status_id: :desc)
    if params[:start_date].present? && params[:due_date].present?
      start_of_start_date = Time.zone.parse(params[:start_date]).beginning_of_day
      end_of_due_date = Time.zone.parse(params[:due_date]).end_of_day
      tag_query = tag_query.where(created_at: start_of_start_date..end_of_due_date)
      mention_query = mention_query.where(created_at: start_of_start_date..end_of_due_date)
    end
    if params[:max_id].present?
      tag_query = tag_query.where('status_id < ?', params[:max_id]).limit(limit)
      mention_query = mention_query.where('status_id < ?', params[:max_id]).limit(limit)
    else
      tag_query = tag_query.limit(limit + offset)
      mention_query = mention_query.limit(limit + offset)
    end
    tag_query.pluck(:status_id) + mention_query.pluck(:status_id)
  end
end
