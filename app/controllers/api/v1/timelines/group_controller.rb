# frozen_string_literal: true

class Api::V1::Timelines::GroupController < Api::BaseController
  before_action :require_user!
  before_action :set_group
  before_action :set_sort_type
  before_action :set_statuses

  after_action :insert_pagination_headers, unless: -> { @statuses.empty? }

  def show
    if current_user
      render json: @statuses,
             each_serializer: REST::StatusSerializer,
             group_id: params[:id], # : todo :
             group_account_relationships: GroupAccountRelationshipsPresenter.new(@statuses.pluck(:account_id), @group.id),
             group_relationships: GroupRelationshipsPresenter.new(@statuses.pluck(:shared_group_id).compact + [params[:id]], current_account.id),
             page_relationships: PageRelationshipsPresenter.new(@statuses.pluck(:shared_page_id).compact, current_account.id),
             event_relationships: EventRelationshipsPresenter.new(@statuses.pluck(:shared_event_id).compact, current_account.id),
             course_relationships: CourseRelationshipsPresenter.new(@statuses.pluck(:shared_course_id).compact, current_account.id),
             project_relationships: ProjectRelationshipsPresenter.new(@statuses.pluck(:shared_course_id).compact, current_account.id),
             recruit_relationships: RecruitRelationshipsPresenter.new(@statuses.pluck(:shared_recruit_id).compact, current_account.id),
             product_relationships: ProductRelationshipsPresenter.new(@statuses.pluck(:shared_product_id).compact, current_account.id),
             music_relationships: MusicRelationshipsPresenter.new(@statuses.pluck(:shared_music_id), current_account.id),
             status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_account.id),
             account_relationships: AccountRelationshipsPresenter.new(@statuses.pluck(:account_id), current_account.id)
    else
      render json: @statuses, each_serializer: REST::StatusSerializer
    end
  end

  def search
    search_results = Search.new({ statuses: result_status_search, accounts: result_account_search, hashtags: [], pages: [], groups: [] })
    render json: search_results, serializer: REST::SearchSerializer, type: %w(statuses accounts),
           account_relationships: AccountRelationshipsPresenter.new(result_account_search.pluck(:id), current_account[:id]),
           status_relationships: StatusRelationshipsPresenter.new(result_status_search.pluck(:id) + result_status_search.pluck(:reblog_of_id).compact, current_account[:id]),
           group_relationships: GroupRelationshipsPresenter.new(@statuses.pluck(:shared_group_id) + @statuses.pluck(:group_id), current_account.id)
  end

  private

  def set_sort_type
    @sort_type = 'newest_activity'
    @sort_type = params[:sort_by] if params[:sort_by] == 'new_post'

    @sort_type
  end

  def set_group
    @group = Group.find_by!(id: params[:id])
  end

  def set_statuses
    @statuses = if @sort_type == 'new_post'
                  from_database
                else
                  from_redis
                end
  end

  def from_redis
    cache_collection status_newest_activity[:statuses], Status
  end

  def status_newest_activity
    group_detail_feed.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id]
    )
  end

  def group_detail_feed
    GroupDetailFeed.new(current_account, @group)
  end

  def from_database
    # cache_collection group_statuses, Status
    statuses = Status.without_hidden.where(group: @group)
    unless @group.group_accounts.where(account_id: current_account.id, role: [:admin, :moderator]).exists?
      statuses.merge!(Status.where.not(account_id: current_account.excluded_from_timeline_account_ids))
    end

    if params[:account_id].present?
      statuses = statuses.where(account_id: params[:account_id])
    end

    if params[:created_at].present?
      created_at_date = DateTime.parse(params[:created_at])
      statuses = statuses.where(created_at: created_at_date.beginning_of_day..created_at_date.end_of_day)
    end

    statuses.merge!(no_replies_scope)
    # statuses.merge!(no_reblogs_scope)
    statuses.merge!(no_post_type_media_scope)
    statuses.merge!(without_scheduled)
    statuses.merge!(without_pending_process_scope)
    statuses.merge!(without_bad_status_scope)
    statuses.merge!(only_media_scope) if truthy_param?(:only_media)
    statuses.merge!(hashtag_scope)    if params[:tagged].present?
    statuses = statuses.without_pending.without_rejected
    statuses = statuses.where.not(id: @group.statuses.includes(:status_pin).where.not(status_pin: { id: nil }).pluck(:status_id))

    cache_collection_paginated_by_id(
      statuses,
      Status,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset)
    )
  end

  def only_media_scope
    Status.joins(:media_attachments).merge(@account.media_attachments.reorder(nil)).group(:id)
  end

  def pinned_scope
    return Status.none if @account.blocking?(current_account)

    @account.pinned_statuses
  end

  def no_replies_scope
    Status.without_replies
  end

  def no_reblogs_scope
    Status.without_reblogs
  end

  def no_post_type_media_scope
    Status.no_post_type_media
  end

  def without_scheduled
    Status.without_scheduled
  end

  def without_pending
    Status.without_pending
  end

  def without_rejected
    Status.without_rejected
  end

  def without_pending_process_scope
    Status.without_pending_process
  end

  def without_bad_status_scope
    Status.without_bad_status
  end

  def hashtag_scope
    tag = Tag.find_normalized(params[:tagged])

    if tag
      Status.tagged_with(tag.id)
    else
      Status.none
    end
  end

  def insert_pagination_headers
    set_pagination_headers(next_path, prev_path)
  end

  def pagination_params(core_params)
    params.slice(:limit).permit(:limit).merge(core_params)
  end

  def next_path
    api_v1_timelines_group_url params[:id], pagination_params(max_id: pagination_max_id)
  end

  def prev_path
    api_v1_timelines_group_url params[:id], pagination_params(min_id: pagination_since_id)
  end

  def pagination_max_id
    @statuses.last.id
  end

  def pagination_since_id
    @statuses.first.id
  end

  def result_status_search
    return [] if params[:q].nil?
    created_by = params[:created_by]

    if params[:created_by]
      created_by = if params[:created_by] == 'friends'
                     current_account.friendships.pluck(:account_id)
                   else
                     [current_account.id]
                   end
    end
    StatusSearchService.new.call(
      params[:q]&.strip,
      account: current_account,
      limit:  limit_param(DEFAULT_STATUSES_LIMIT),
      offset: params[:offset],
      group_id: @group.id,
      min_id: params[:start_time] ? Mastodon::Snowflake.id_at(DateTime.parse(params[:start_time]).to_i) : nil,
      max_id: params[:end_time] ? Mastodon::Snowflake.id_at(DateTime.parse(params[:end_time]).to_i) : nil,
      created_by: created_by,
      created_year: params[:created_year],
      sort_by: params[:sort_by]
    )
  end

  def result_account_search
    return [] if params[:q].nil?
    return [] if params[:created_by]
    return [] if params[:offset]
    @group.accounts.merge(Account.search_by_name(params[:q])).page(1).per(5)
  end
end
