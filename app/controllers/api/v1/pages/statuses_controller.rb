# frozen_string_literal: true

class Api::V1::Pages::StatusesController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:statuses' }
  before_action :set_page

  def index
    @statuses = load_statuses
    render json: @statuses, each_serializer: REST::StatusSerializer,
           group_relationships: GroupRelationshipsPresenter.new(@statuses.pluck(:shared_group_id) + @statuses.pluck(:group_id), current_account.id),
           page_relationships: PageRelationshipsPresenter.new(@statuses.pluck(:shared_page_id) + @statuses.pluck(:page_id) + @statuses.pluck(:page_owner_id), current_account.id),
           event_relationships: EventRelationshipsPresenter.new(@statuses.pluck(:shared_event_id), current_account.id),
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_account.id),
           page_id: params[:role] == 'page' ? @page.id : nil
  end

  private

  def set_page
    @page = Page.where.not(status: 'closed').find(params[:page_id])
  end

  def load_statuses
    cached_account_statuses
  end

  def cached_account_statuses
    statuses = @page.statuses

    statuses.merge!(only_media_scope) if truthy_param?(:only_media)
    statuses.merge!(no_replies_scope) if truthy_param?(:exclude_replies)
    statuses.merge!(no_reblogs_scope) if truthy_param?(:exclude_reblogs)
    statuses.merge!(hashtag_scope) if params[:tagged].present?
    if truthy_param?(:post_type_moment)
      statuses.merge!(with_post_type_moment)
    else
      statuses.merge!(post_type_distribute_feed)
    end
    statuses.merge!(without_pending_process_scope)
    statuses.merge!(without_bad_status_scope)

    statuses = statuses.reorder(backdated_timestamp: :desc)
    cache_collection_paginated_by_backdated_time(
      statuses,
      Status,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_backdated_time)
    )
  end

  def only_media_scope
    Status.joins(:media_attachments).merge(@account.media_attachments.reorder(nil)).group(:id)
  end

  def no_replies_scope
    Status.without_replies
  end

  def no_reblogs_scope
    Status.without_reblogs
  end

  def post_type_distribute_feed
    Status.post_type_distribute_feed
  end

  def without_pending_process_scope
    Status.without_pending_process
  end

  def without_bad_status_scope
    Status.without_bad_status
  end

  def no_post_in_group_or_page_or_event
    Status.no_post_in_group_or_page_or_event
  end

  def hashtag_scope
    tag = Tag.find_normalized(params[:tagged])

    if tag
      Status.tagged_with(tag.id)
    else
      Status.none
    end
  end

  def with_post_type_moment
    Status.with_post_type_moment
  end

  def pagination_params(core_params)
    params.slice(:limit, :only_media, :exclude_replies).permit(:limit, :only_media, :exclude_replies).merge(core_params)
  end

  def insert_pagination_headers
    set_pagination_headers(next_path, prev_path)
  end

  def next_path
    if records_continue?
      api_v1_account_statuses_url pagination_params(max_id: pagination_max_id)
    end
  end

  def prev_path
    unless @statuses.empty?
      api_v1_account_statuses_url pagination_params(min_id: pagination_since_id)
    end
  end

  def records_continue?
    @statuses.size == limit_param(DEFAULT_STATUSES_LIMIT)
  end

  def pagination_max_id
    @statuses.last.id
  end

  def pagination_since_id
    @statuses.first.id
  end

  def result_status_search
    return [] if params[:q].nil?
    visibility = [:public]
    if current_account.id == @account.id
      visibility << :friend
      visibility << :private
    elsif current_account.friends?(@account)
      visibility << :friend
    end

    StatusSearchService.new.call(
      params[:q]&.strip,
      account: current_account,
      limit: limit_param(DEFAULT_STATUSES_LIMIT),
      offset: params[:offset],
      min_id: params[:start_time] ? Mastodon::Snowflake.id_at(DateTime.parse(params[:start_time]).to_i) : nil,
      max_id: params[:end_time] ? Mastodon::Snowflake.id_at(DateTime.parse(params[:end_time]).to_i) : nil,
      searchable_by: @account.id,
      visibility: visibility,
      created_year: params[:created_year]
    )
  end

  def backdated
    Status.backdated
  end
end
