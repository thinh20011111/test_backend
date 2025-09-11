# frozen_string_literal: true

class Api::V1::Timelines::EventController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:statuses' }
  before_action :set_event
  before_action :require_user!

  after_action :insert_pagination_headers, unless: -> { truthy_param?(:pinned) }, only: [:index]

  def show
    @statuses = load_statuses

    list_mentions = Mention.where(status_id: @statuses.pluck(:id)).distinct.pluck(:account_id)
    list_tags = StatusTag.where(status_id: @statuses.pluck(:id), entity_type: 'Account').distinct.pluck(:account_id)

    render json: @statuses, each_serializer: REST::StatusSerializer,
           group_relationships: GroupRelationshipsPresenter.new(@statuses.pluck(:shared_group_id), current_account.id),
           page_relationships: PageRelationshipsPresenter.new(@statuses.pluck(:shared_page_id), current_account.id),
           event_relationships: EventRelationshipsPresenter.new(@statuses.pluck(:shared_event_id), current_account.id),
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_account.id),
           account_relationships: AccountRelationshipsPresenter.new(list_mentions.to_a.compact + list_tags.to_a.compact + @statuses.pluck(:share_status_account_id).compact, current_account.id)
  end

  private

  def set_event
    @event = Event.find(params[:id])
  end

  def load_statuses
    cached_event_statuses
  end

  def cached_event_statuses
    statuses = Status.without_hidden.where(event: @event)
    if !@event.event_hosts.where(account_id: current_account.id).exists? || @event.account_id != current_account.id
      statuses.merge!(Status.where.not(account_id: current_account.excluded_from_timeline_account_ids))
    end

    statuses.merge!(no_replies_scope)
    statuses.merge!(no_reblogs_scope)
    statuses.merge!(no_post_type_media_scope)
    statuses.merge!(only_media_scope) if truthy_param?(:only_media)
    statuses.merge!(hashtag_scope)    if params[:tagged].present?
    statuses.merge!(Status.where.not(post_type: 'event_banner')) if params[:tagged].present?

    cache_collection_paginated_by_id(
      statuses,
      Status,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id)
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

  def hashtag_scope
    tag = Tag.find_normalized(params[:tagged])

    if tag
      Status.tagged_with(tag.id)
    else
      Status.none
    end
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
end
